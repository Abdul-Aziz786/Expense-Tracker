#!/usr/bin/env python3
"""Idempotent reset + demo seed for the Supabase test user.

Reads SUPABASE_URL / SUPABASE_ANON_KEY from the repo .env (bare KEY=value
format), signs in over the Auth REST API, hard-deletes every synchronized row
owned by that user (RLS-scoped), then inserts the same deterministic demo
dataset used by supabase/seed_test_user.sql.

No third-party dependencies. Secrets are never printed.
"""

from __future__ import annotations

import json
import os
import ssl
import sys
import urllib.error
import urllib.parse
import urllib.request
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

TABLES = (
    "accounts",
    "categories",
    "transactions",
    "budgets",
    "category_budgets",
    "goals",
    "recurring_rules",
)

# Account names/types mirror AccountTypeX.label and AccountType.wireValue.
ACCOUNT_SPECS = (
    ("Cash", "cash", True),
    ("Bank Account", "bank", False),
    ("Credit Card", "creditCard", False),
    ("Wallet", "wallet", False),
    ("Savings Account", "savings", False),
)

# (name, iconName, colorValue) copied from lib/core/constants.dart.
EXPENSE_CATEGORY_SPECS = (
    ("Food", "restaurant", 0xFFFF7043),
    ("Travel", "flight", 0xFF42A5F5),
    ("Shopping", "shopping_bag", 0xFFEC407A),
    ("Bills", "receipt_long", 0xFF5C6BC0),
    ("Rent", "home", 0xFF8D6E63),
    ("Entertainment", "movie", 0xFFAB47BC),
    ("Health", "health_and_safety", 0xFF66BB6A),
    ("Education", "school", 0xFF29B6F6),
    ("Subscription", "subscriptions", 0xFF7E57C2),
    ("Other", "category", 0xFF9E9E9E),
)
INCOME_CATEGORY_SPECS = (
    ("Salary", "payments", 0xFF43A047),
    ("Freelance", "work", 0xFF1E88E5),
    ("Business", "storefront", 0xFF8E24AA),
    ("Investment", "trending_up", 0xFF00897B),
    ("Gift", "card_giftcard", 0xFFEF6C00),
    ("Other", "category", 0xFF9E9E9E),
)

# (suffix, type, amountCents, account, (category type, category name), note,
#  hours ago, isRecurring, recurring rule key or None)
TRANSACTION_SPECS = (
    ("01", "income", 350000, "Bank Account", ("income", "Salary"), "Monthly salary", 48, False, None),
    ("02", "expense", 6842, "Cash", ("expense", "Food"), "Groceries", 3, False, None),
    ("03", "expense", 550, "Wallet", ("expense", "Food"), "Morning coffee", 22, False, None),
    ("04", "expense", 2450, "Credit Card", ("expense", "Travel"), "Train ticket", 64, False, None),
    ("05", "income", 45000, "Bank Account", ("income", "Freelance"), "Logo design", 96, False, None),
    ("06", "expense", 8900, "Bank Account", ("expense", "Bills"), "Electricity bill", 120, False, None),
    ("07", "expense", 3200, "Credit Card", ("expense", "Entertainment"), "Movie night", 144, False, None),
    ("08", "expense", 2350, "Cash", ("expense", "Health"), "Pharmacy", 168, False, None),
    ("09", "expense", 120000, "Bank Account", ("expense", "Rent"), "Monthly rent", 240, True,
     "seed-test-user:recurring-rule:rent"),
    ("10", "income", 5000, "Savings Account", ("income", "Gift"), "Birthday gift", 288, False, None),
)

BUDGET_KEY = "seed-test-user:budget:current"
CATEGORY_BUDGET_SPECS = (
    ("seed-test-user:category-budget:Food", ("expense", "Food"), 40000),
    ("seed-test-user:category-budget:Bills", ("expense", "Bills"), 30000),
)
GOAL_KEY = "seed-test-user:goal:emergency-fund"

# The curated rows above stay intact for QA scripts. Generated rows extend the
# history to 220 transactions so cloud pulls and paging see more than four
# pages without relying on a manual stress script. Override for stress data:
#   SAMPLE_TRANSACTION_COUNT=10000 python3 supabase/reset_test_user.py
SAMPLE_TRANSACTION_COUNT = int(os.environ.get("SAMPLE_TRANSACTION_COUNT", "210"))
# 16h apart by default; large runs tighten the spacing to stay within ~2 years.
SAMPLE_SPACING_HOURS = max(1, min(16, 17520 // max(SAMPLE_TRANSACTION_COUNT, 1)))
SAMPLE_ACCOUNT_NAMES = tuple(name for name, _, _ in ACCOUNT_SPECS)
SAMPLE_EXPENSE_CATEGORY_NAMES = tuple(name for name, _, _ in EXPENSE_CATEGORY_SPECS)
SAMPLE_INCOME_CATEGORY_NAMES = tuple(name for name, _, _ in INCOME_CATEGORY_SPECS)
SAMPLE_EXPENSE_NOTES = (
    "Coffee and pastry",
    "Groceries",
    "Taxi ride",
    "Lunch",
    "New book",
    "Fuel",
    "Pharmacy",
    "Movie ticket",
    "Internet bill",
    "Weekend trip",
    "Dinner with friends",
    "Gym membership",
)
SAMPLE_INCOME_NOTES = (
    "Freelance invoice",
    "Dividend",
    "Cashback",
    "Bonus",
    "Refund",
    "Gift",
)


class ResetError(Exception):
    """A failure that is safe to show to the user."""


def stable_id(key: str) -> str:
    """Same convention as Dart AppUtils.stableId (UUID v5 over Namespace.url)."""
    return str(uuid.uuid5(uuid.NAMESPACE_URL, key))


def account_id(name: str) -> str:
    return stable_id(f"default-account:{name}")


def category_id(kind: str, name: str) -> str:
    return stable_id(f"default-category:{kind}:{name}")


def iso(value: datetime) -> str:
    return value.astimezone(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z")


def metadata(fields: dict[str, object], at: datetime) -> tuple[str, str]:
    """Build the TEXT columns consumed by SyncRecord (camelCase field names)."""
    stamp = iso(at)
    base = json.dumps(fields, separators=(",", ":"), ensure_ascii=False)
    revisions = json.dumps(
        {key: {"at": stamp, "device": "seed"} for key in fields},
        separators=(",", ":"),
    )
    return base, revisions


def row(
    entity_id: str,
    user_id: str,
    now: datetime,
    fields: dict[str, object],
    data: dict[str, object],
) -> dict[str, object]:
    base, revisions = metadata(fields, now)
    result: dict[str, object] = {
        "id": entity_id,
        "user_id": user_id,
        "created_at": iso(now),
        "updated_at": iso(now),
        "deleted_at": None,
        "sync_status": "synced",
        "base_snapshot": base,
        "field_revisions": revisions,
    }
    result.update(data)
    return result


def generated_transaction_specs() -> list[
    tuple[str, str, int, str, tuple[str, str], str, int, bool, str | None]
]:
    """Deterministic extra history; suffixes 011..220 never collide with 01..10."""
    base = len(TRANSACTION_SPECS)
    specs: list[tuple[str, str, int, str, tuple[str, str], str, int, bool, str | None]] = []
    for offset in range(SAMPLE_TRANSACTION_COUNT):
        index = base + offset + 1
        suffix = f"{index:03d}"
        is_income = index % 7 == 0
        kind = "income" if is_income else "expense"
        category_names = (
            SAMPLE_INCOME_CATEGORY_NAMES if is_income else SAMPLE_EXPENSE_CATEGORY_NAMES
        )
        notes = SAMPLE_INCOME_NOTES if is_income else SAMPLE_EXPENSE_NOTES
        account = SAMPLE_ACCOUNT_NAMES[index % len(SAMPLE_ACCOUNT_NAMES)]
        category = category_names[index % len(category_names)]
        note = f"{notes[index % len(notes)]} #{suffix}"
        amount = (
            12000 + (index * 977) % 180000
            if is_income
            else 350 + (index * 137) % 24500
        )
        specs.append(
            (
                suffix,
                kind,
                amount,
                account,
                (kind, category),
                note,
                289 + offset * SAMPLE_SPACING_HOURS,
                False,
                None,
            )
        )
    return specs


def build_rows(user_id: str, now: datetime) -> dict[str, list[dict[str, object]]]:
    month = now.astimezone(timezone.utc).strftime("%Y-%m")
    rows: dict[str, list[dict[str, object]]] = {table: [] for table in TABLES}

    for name, kind, is_default in ACCOUNT_SPECS:
        rows["accounts"].append(
            row(
                account_id(name),
                user_id,
                now,
                {
                    "name": name,
                    "type": kind,
                    "currencyCode": "INR",
                    "isDefault": is_default,
                    "colorValue": None,
                    "note": "",
                },
                {
                    "name": name,
                    "type": kind,
                    "currency_code": "INR",
                    "is_default": is_default,
                    "color_value": None,
                    "note": "",
                },
            )
        )

    all_categories = (
        [("expense", *spec) for spec in EXPENSE_CATEGORY_SPECS]
        + [("income", *spec) for spec in INCOME_CATEGORY_SPECS]
    )
    for sort_order, (kind, name, icon, color) in enumerate(all_categories):
        cat_id = category_id(kind, name)
        rows["categories"].append(
            row(
                cat_id,
                user_id,
                now,
                {
                    "name": name,
                    "type": kind,
                    "iconName": icon,
                    "colorValue": color,
                    "archived": False,
                    "isCustom": True,
                    "sortOrder": sort_order,
                },
                {
                    "name": name,
                    "type": kind,
                    "icon_name": icon,
                    "color_value": color,
                    "archived": False,
                    "is_custom": True,
                    "sort_order": sort_order,
                },
            )
        )

    transaction_specs = (*TRANSACTION_SPECS, *generated_transaction_specs())
    for suffix, kind, amount, account, cat, note, hours_ago, recurring, rule_key in transaction_specs:
        occurred = now - timedelta(hours=hours_ago)
        occurred_at = iso(occurred)
        account_ref = account_id(account)
        category_ref = category_id(*cat)
        rule_ref = stable_id(rule_key) if rule_key else None
        rows["transactions"].append(
            row(
                stable_id(f"seed-test-user:transaction:{suffix}"),
                user_id,
                now,
                {
                    "amountCents": amount,
                    "type": kind,
                    "categoryId": category_ref,
                    "accountId": account_ref,
                    "note": note,
                    "occurredAt": occurred_at,
                    "attachmentPath": None,
                    "isRecurring": recurring,
                    "recurringRuleId": rule_ref,
                },
                {
                    "account_id": account_ref,
                    "category_id": category_ref,
                    "type": kind,
                    "amount_cents": amount,
                    "note": note,
                    "occurred_at": occurred_at,
                    "attachment_path": None,
                    "is_recurring": recurring,
                    "recurring_rule_id": rule_ref,
                },
            )
        )

    budget_amount = 250000
    rows["budgets"].append(
        row(
            stable_id(BUDGET_KEY),
            user_id,
            now,
            {"monthKey": month, "amountCents": budget_amount},
            {"month_key": month, "amount_cents": budget_amount},
        )
    )

    for key, cat, amount in CATEGORY_BUDGET_SPECS:
        category_ref = category_id(*cat)
        rows["category_budgets"].append(
            row(
                stable_id(key),
                user_id,
                now,
                {"monthKey": month, "categoryId": category_ref, "amountCents": amount},
                {"month_key": month, "category_id": category_ref, "amount_cents": amount},
            )
        )

    target_date = iso(now + timedelta(days=180))
    rows["goals"].append(
        row(
            stable_id(GOAL_KEY),
            user_id,
            now,
            {
                "name": "Emergency Fund",
                "targetCents": 1000000,
                "savedCents": 250000,
                "targetDate": target_date,
                "iconName": "savings",
            },
            {
                "name": "Emergency Fund",
                "target_cents": 1000000,
                "saved_cents": 250000,
                "target_date": target_date,
                "icon_name": "savings",
            },
        )
    )

    next_run = iso(now + timedelta(days=30))
    rows["recurring_rules"].append(
        row(
            stable_id("seed-test-user:recurring-rule:rent"),
            user_id,
            now,
            {
                "name": "Monthly Rent",
                "type": "expense",
                "amountCents": 120000,
                "categoryId": category_id("expense", "Rent"),
                "accountId": account_id("Bank Account"),
                "note": "Recurring rent payment",
                "frequency": "monthly",
                "nextRunDate": next_run,
                "lastCreatedAt": None,
                "isActive": True,
            },
            {
                "name": "Monthly Rent",
                "type": "expense",
                "amount_cents": 120000,
                "category_id": category_id("expense", "Rent"),
                "account_id": account_id("Bank Account"),
                "note": "Recurring rent payment",
                "frequency": "monthly",
                "next_run_date": next_run,
                "last_created_at": None,
                "is_active": True,
            },
        )
    )
    return rows


def load_env(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    if not path.exists():
        return values
    with path.open(encoding="utf-8") as handle:
        for raw in handle:
            line = raw.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            values[key.strip()] = value.strip().strip('"').strip("'")
    return values


def ssl_context() -> ssl.SSLContext:
    """Use the operating-system CA bundle when Python's default store is empty."""
    for cafile in (
        "/etc/ssl/cert.pem",
        "/usr/local/etc/openssl@3/cert.pem",
        "/opt/homebrew/etc/openssl@3/cert.pem",
    ):
        if Path(cafile).exists():
            return ssl.create_default_context(cafile=cafile)
    return ssl.create_default_context()


SSL_CONTEXT = ssl_context()


def request_json(
    method: str,
    url: str,
    headers: dict[str, str],
    body: object | None = None,
) -> tuple[int, object | None]:
    data = None if body is None else json.dumps(body, separators=(",", ":")).encode("utf-8")
    request = urllib.request.Request(url, data=data, method=method)
    for key, value in headers.items():
        request.add_header(key, value)
    try:
        for attempt in range(3):
            try:
                with urllib.request.urlopen(request, timeout=30, context=SSL_CONTEXT) as response:
                    raw = response.read()
                    return response.status, json.loads(raw) if raw else None
            except TimeoutError:
                # Requests occasionally stall; every write here is safe to repeat.
                if attempt == 2:
                    raise ResetError(f"{method} request timed out after 3 attempts") from None
    except urllib.error.HTTPError as error:
        raw = error.read()
        detail = ""
        try:
            parsed = json.loads(raw)
            if isinstance(parsed, dict):
                detail = str(parsed.get("message") or parsed.get("msg") or parsed.get("error") or "")
        except (ValueError, TypeError):
            pass
        suffix = f": {detail[:300]}" if detail else ""
        raise ResetError(f"{method} request failed (HTTP {error.code}){suffix}") from None
    except urllib.error.URLError as error:
        raise ResetError(f"{method} request failed (network error): {error.reason}") from None


def sign_in(base_url: str, anon_key: str, email: str, password: str) -> tuple[str, str]:
    status, payload = request_json(
        "POST",
        f"{base_url}/auth/v1/token?grant_type=password",
        {"apikey": anon_key, "Content-Type": "application/json"},
        {"email": email, "password": password},
    )
    if status != 200 or not isinstance(payload, dict):
        raise ResetError("sign-in did not return a valid response")
    token = payload.get("access_token")
    user = payload.get("user")
    user_id = user.get("id") if isinstance(user, dict) else None
    user_email = user.get("email") if isinstance(user, dict) else None
    if not token or not user_id:
        raise ResetError("sign-in response is missing access_token or user.id")
    if isinstance(user_email, str) and user_email.lower() != email.lower():
        raise ResetError("signed-in account does not match TEST_EMAIL")
    return str(token), str(user_id)


def rest(
    method: str,
    base_url: str,
    anon_key: str,
    token: str,
    table: str,
    *,
    query: str | None = None,
    body: object | None = None,
) -> None:
    url = f"{base_url}/rest/v1/{table}" + (f"?{query}" if query else "")
    request_json(
        method,
        url,
        {
            "apikey": anon_key,
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
            # merge-duplicates makes a retried insert batch idempotent.
            "Prefer": "return=minimal,resolution=merge-duplicates",
        },
        body,
    )


def chunks(items: list[dict[str, object]], size: int = 500):
    for start in range(0, len(items), size):
        yield items[start : start + size]


def main() -> None:
    env = load_env(Path(__file__).resolve().parent.parent / ".env")
    base_url = (os.environ.get("SUPABASE_URL") or env.get("SUPABASE_URL") or "").rstrip("/")
    anon_key = os.environ.get("SUPABASE_ANON_KEY") or env.get("SUPABASE_ANON_KEY") or ""
    email = os.environ.get("TEST_EMAIL") or env.get("TEST_EMAIL") or "test@email.com"
    password = os.environ.get("TEST_PASSWORD") or env.get("TEST_PASSWORD") or "123456"
    if not base_url or not anon_key:
        raise ResetError("SUPABASE_URL and SUPABASE_ANON_KEY must be set in .env or the environment")

    token, user_id = sign_in(base_url, anon_key, email, password)
    scope = urllib.parse.urlencode({"user_id": f"eq.{user_id}"})

    for table in TABLES:
        rest("DELETE", base_url, anon_key, token, table, query=scope)
    # Currency is an account preference, not part of the demo dataset, but a
    # QA reset should start from the default too.
    rest("DELETE", base_url, anon_key, token, "user_preferences", query=scope)

    rows = build_rows(user_id, datetime.now(timezone.utc))
    for table in TABLES:
        for batch in chunks(rows[table]):
            rest("POST", base_url, anon_key, token, table, body=batch)

    total = sum(len(items) for items in rows.values())
    print(
        f"Demo data reset complete: {total} rows inserted "
        f"({len(rows['transactions'])} transactions)."
    )


if __name__ == "__main__":
    try:
        main()
    except ResetError as exc:
        print(f"reset_test_user: {exc}", file=sys.stderr)
        sys.exit(1)
    except Exception as exc:  # noqa: BLE001 - avoid leaking secrets in tracebacks
        print(f"reset_test_user: unexpected failure ({type(exc).__name__})", file=sys.stderr)
        sys.exit(1)
