"""Phrase generator: thousands of varied, labelled bank messages from small pieces of wording.

Training data only (the test sets never come from here). Writes ~/clutch-bench/gen.jsonl.

    python3 pipeline/bench/gen.py [--n 4000]
"""

import argparse
import json
import random
from pathlib import Path

R = random.Random(7)
pick = R.choice

BANKS = [("HDFC Bank", "HDFCBK"), ("ICICI Bank", "ICICIB"), ("SBI", "SBIINB"), ("Axis Bank", "AXISBK"),
         ("Kotak Bank", "KOTAKB"), ("IDFC FIRST Bank", "IDFCFB"), ("YES BANK", "YESBNK"), ("AU Bank", "AUBANK"),
         ("Federal Bank", "FEDBNK"), ("IndusInd Bank", "INDUSB"), ("Bank of Baroda", "BOBTXN"),
         ("PNB", "PNBSMS"), ("Canara Bank", "CANBNK"), ("Union Bank", "UNIONB"), ("IDBI Bank", "IDBIBK"),
         ("RBL Bank", "RBLBNK"), ("HSBC", "HSBCIN"), ("Standard Chartered", "SCBANK"), ("OneCard", "ONECRD"),
         ("SBI Card", "SBICRD"), ("Amex", "AMEXIN"), ("Indian Bank", "INDBNK"), ("DBS Bank", "DBSBNK")]
SHOPS = ["SWIGGY", "ZOMATO", "AMAZON", "FLIPKART", "MYNTRA", "BLINKIT", "ZEPTO", "BIGBASKET", "DMART",
         "RELIANCE FRESH", "UBER", "OLA", "RAPIDO", "IRCTC", "MAKEMYTRIP", "BOOKMYSHOW", "PVR INOX", "NETFLIX",
         "SPOTIFY", "YOUTUBE", "GOOGLE PLAY", "APPLE", "AIRTEL", "JIO", "HP PETROL PUMP", "INDIAN OIL",
         "APOLLO PHARMACY", "CROMA", "DECATHLON", "NYKAA", "LENSKART", "STARBUCKS", "DOMINOS", "KFC",
         "SRI SAI MEDICALS", "LAKSHMI TIFFINS", "OM SAI KIRANA", "CHAI POINT", "FRESH MART", "NOBROKER"]
PEOPLE = ["RAHUL S", "PRIYA M", "ANIL KUMAR", "SNEHA REDDY", "VIKRAM SINGH", "FATIMA K", "JOHN D", "MEENA P",
          "RAVI TEJA", "DEEPA N", "ARJUN V", "KAVYA R", "SURESH BABU", "NAZIA H", "MOHAN LAL"]
SUBS = ["NETFLIX", "SPOTIFY", "YOUTUBE PREMIUM", "AMAZON PRIME", "JIOHOTSTAR", "GOOGLE ONE", "APPLE MEDIA",
        "LIC PREMIUM", "HDFC LIFE", "TATA AIG", "AIRTEL POSTPAID", "ACT FIBERNET", "BESCOM", "SIP AXIS MF",
        "ZEE5", "SONYLIV", "DISNEY+", "MICROSOFT 365", "CULT.FIT"]
LENDERS = ["BAJAJ FINANCE", "HOME CREDIT", "HDFC HOME LOAN", "ICICI PERSONAL LOAN", "TATA CAPITAL",
           "SBI CAR LOAN", "ZESTMONEY", "FLIPKART PAY LATER", "AMAZON PAY LATER", "KREDITBEE"]


def amount(lo=10, hi=50000):
    v = R.choice([R.randint(lo, hi), round(R.uniform(lo, min(hi, 3000)), 2)])
    s = f"{v:,.2f}" if R.random() < .6 else (f"{v:,.0f}" if isinstance(v, int) else f"{v:.2f}")
    if v >= 100000 and R.random() < .5:  # Indian grouping
        s = s.replace(",", "")
        i = s.split(".")[0]
        s = i[:-5] + "," + i[-5:-3] + "," + i[-3:] + ("." + s.split(".")[1] if "." in s else "")
    return s, pick(["Rs.", "Rs ", "INR ", "INR", "Rs. ", "₹", "₹ "]) + s


def acct():
    return pick(["A/c XX", "A/c *", "a/c no. XXXXXX", "Account ending ", "AC X", "A/C XXXX", "account XX"]) + str(R.randint(1000, 9999))


def card(credit=None):
    kind = pick(["Credit Card", "Debit Card", "Card"]) if credit is None else ("Credit Card" if credit else "Debit Card")
    return f"{kind} {pick(['XX', 'ending ', 'x', '**'])}{R.randint(1000, 9999)}"


def date():
    d, m = R.randint(1, 28), R.randint(1, 12)
    mon = "JanFebMarAprMayJunJulAugSepOctNovDec"[(m - 1) * 3:m * 3]
    return pick([f"{d:02d}-{m:02d}-26", f"{d:02d}-{mon}-26", f"{d:02d}/{m:02d}/2026", f"{d:02d}{mon}26",
                 f"{d} {mon} 2026", f"{d:02d}-{m:02d}-2026 {R.randint(0, 23):02d}:{R.randint(0, 59):02d}"])


def ref():
    return pick(["UPI Ref ", "Ref No ", "RRN ", "UPI Ref No. ", "Txn ID ", "IMPS Ref no ", "Ref:"]) + str(R.randint(10**11, 10**12 - 1))


def vpa(name):
    return pick([name.lower().split()[0] + "@okicici", name.lower().replace(" ", "") + "@ybl",
                 name.lower().split()[0] + ".99@oksbi", "paytmqr" + str(R.randint(1000, 9999)) + "@paytm"])


def tail(bank):
    return pick(["", f" -{bank}", f" - {bank}", " Not you? Call 18001234567", f". Not you? SMS BLOCK to 56161 -{bank}",
                 f" Avl Bal {amount(500, 90000)[1]}", f". Avl Lmt: {amount(5000, 300000)[1]}", " -Team " + bank,
                 " If not done by you, report at once.", ""])


def greet():
    return pick(["", "", "Dear Customer, ", "Dear Cardholder, ", "Dear Cardmember, ", "Alert: ", "Txn Alert: "])


def payment(b):
    s, a = amount()
    who = pick(SHOPS + PEOPLE)
    return a, s, pick([
        f"{a} debited from {acct()} on {date()} to VPA {vpa(who)}. {ref()}",
        f"{a} spent on your {b} {card()} at {who} on {date()}.",
        f"Your {acct()} is debited by {a} on {date()} towards {who}. {ref()}",
        f"Paid {a} to {who} from {acct()} via UPI on {date()}. {ref()}",
        f"Txn of {a} done on {card()} at {who} on {date()}.",
        f"{a} has been debited from your account {acct()} for a purchase at {who} on {date()}.",
        f"You have done a UPI txn of {a} to {who} on {date()} from {acct()}.",
        f"Your {card()} was used for {a} at {who} on {date()}.",
        f"Thank you for using {b} {card()} for {a} at {who} on {date()}.",
        f"{a} transferred from {acct()} to {who} on {date()} via IMPS. {ref()}",
        f"Purchase of {a} at {who} on {card()} on {date()} is successful.",
        f"Sent {a} from {acct()} to {vpa(who)} on {date()}.",
    ])


def money_in(b):
    s, a = amount(50, 120000)
    who = pick(PEOPLE + ["ACME TECH PVT LTD", "INFOSYS LTD", "RAZORPAY PAYOUT", "ZERODHA BROKING"])
    return a, s, pick([
        f"{a} credited to {acct()} on {date()} by VPA {vpa(who)}. {ref()}",
        f"Your {acct()} is credited with {a} on {date()} by NEFT from {who}.",
        f"Received {a} in your {acct()} from {who} on {date()}. {ref()}",
        f"{acct()} credited for {a} on {date()} - salary from {who}.",
        f"{a} has been deposited in your {acct()} on {date()} via IMPS from {who}.",
        f"Interest of {a} credited to your Savings {acct()} on {date()}.",
        f"Money received! {a} from {who} added to {acct()} on {date()}.",
        f"{a} credited to your account {acct()} by transfer from {who} on {date()}.",
        f"You've received {a} from {vpa(who)} in {acct()}. {ref()}",
    ])


def refund(b):
    s, a = amount(10, 30000)
    who = pick(SHOPS)
    return a, s, pick([
        f"Refund of {a} from {who} credited to your {card()} on {date()}.",
        f"{a} credited back to {acct()} on {date()} for reversal of {ref()}.",
        f"{a} reversed to your {acct()} against failed txn {ref()} dated {date()}.",
        f"Your refund of {a} for the order at {who} has been processed to {card()}.",
        f"{a} towards the reversal of transaction {ref()} will be credited to your account within 48 hrs.",
        f"{who} has refunded {a} to your {b} {card()} on {date()}.",
        f"{a} received in {acct()} as refund from {who} on {date()}.",
        f"Amount of {a} for your cancelled order at {who} has been credited to {acct()}.",
        f"{a} has been credited to your account {acct()} against your earlier card txn {ref()}.",
    ])


def hold(b):
    s, a = pick([("1.00", "Rs.1.00"), ("1", "Re.1"), ("2.00", "Rs 2.00"), ("1", "INR 1"), ("5.00", "Rs.5.00"),
                 ("2", "Rs 2"), ("1.00", "₹1.00")])
    who = pick(["GOOGLE", "APPLE", "UBER", "NETFLIX", "AMAZON", "MICROSOFT", "SPOTIFY", "AWS", "OPENAI"])
    return a, s, pick([
        f"{a} charged on your {card()} by {who} for card verification. It will be reversed.",
        f"{a} debited from {acct()} for e-mandate registration with {who}. Amount will be refunded.",
        f"A temporary hold of {a} placed on {card()} by {who} to verify your card. It will be released.",
        f"{a} authorisation by {who} on {card()} to validate the card; this is not a charge and will be reversed.",
        f"{a} debited for UPI AutoPay mandate validation by {who}. Refundable within 3 days.",
        f"Verification charge {a} on {card()} at {who}, to be credited back shortly.",
    ])


def card_bill(b):
    s, a = amount(500, 150000)
    return a, s, pick([
        f"Payment of {a} received on your {b} {card(True)} on {date()}. Thank you.",
        f"{a} debited from {acct()} on {date()} towards credit card bill payment for {card(True)}.",
        f"We have received your payment of {a} towards {card(True)}. Your limit is restored.",
        f"Thank you for paying {a} on your {card(True)} on {date()}. Outstanding is now {amount(0, 9000)[1]}.",
        f"{a} paid to {pick(['CRED', 'BillDesk', 'PhonePe', 'cred.club@axisb'])} from {acct()} for card bill {card(True)}.",
        f"Your {card(True)} payment of {a} on {date()} has been credited.",
        f"{a} towards CC payment {card(True)} debited from {acct()} on {date()}.",
    ])


def emi(b):
    s, a = amount(300, 40000)
    who = pick(LENDERS + SHOPS[:12])
    n = R.randint(3, 24)
    return a, s, pick([
        f"EMI of {a} for loan a/c XXXX{R.randint(1000, 9999)} debited from {acct()} on {date()}.",
        f"Your purchase at {who} has been converted to {n} EMIs of {a} on {card(True)}.",
        f"{a} debited from {acct()} towards EMI for {who} via NACH on {date()}.",
        f"EMI {R.randint(1, n)} of {n}: {a} billed on your {card(True)} for {who}.",
        f"ACH debit of {a} for {who} EMI processed from {acct()} on {date()}.",
        f"Your {who} EMI of {a} has been auto-debited from {acct()} on {date()}.",
        f"Instalment of {a} towards your {who} loan received on {date()}.",
    ])


def autopay(b):
    s, a = amount(49, 15000)
    who = pick(SUBS)
    return a, s, pick([
        f"{a} debited from {acct()} on {date()} towards SI/AutoPay for {who}.",
        f"UPI AutoPay: {a} paid to {who} from {acct()} on {date()}.",
        f"Recurring payment of {a} for {who} charged to {card()} on {date()}.",
        f"Your mandate for {who} executed: {a} debited from {acct()} on {date()}.",
        f"NACH debit of {a} for {who} processed from {acct()} on {date()}.",
        f"{a} charged on {card()} for {who} subscription as per standing instruction.",
        f"Your transaction of {a} using {card()} has been processed basis your standing instruction for {who}.",
        f"e-Mandate debit: {a} to {who} from {acct()} on {date()}.",
    ])


def cashback(b):
    s, a = amount(5, 2000)
    who = pick(SHOPS)
    return a, s, pick([
        f"Cashback of {a} credited to your {card()} for your {who} txn.",
        f"Congrats! You earned {a} cashback on {who}, credited to {acct()}.",
        f"Instant discount of {a} applied on your {card(True)} purchase at {who}.",
        f"Coupon applied! {a} off on your {who} order paid with {card()}.",
        f"{a} credited to {acct()} as cashback for paying at {who} via UPI.",
        f"Offer benefit of {a} credited to your {card(True)} for spends at {who}.",
        f"You saved {a} with the {b} offer at {who}; it has been credited to {card()}.",
    ])


def declined(b):
    s, a = amount()
    who = pick(SHOPS + PEOPLE)
    why = pick(["insufficient balance", "incorrect PIN", "wrong OTP", "online usage disabled",
                "international usage disabled", "limit exceeded", "technical error"])
    return a, s, pick([
        f"Txn of {a} at {who} on {card()} declined due to {why}.",
        f"Your UPI payment of {a} to {who} failed. Amount not debited.",
        f"Transaction of {a} using {card()} at {who} could not be processed due to {why}.",
        f"{a} to {vpa(who)} from {acct()} failed. No money was deducted.",
        f"Your {card()} txn of {a} was declined: {why}.",
        f"Payment failed: {a} at {who}. {why.capitalize()}. Charges may apply on declined txns.",
    ])


def notice(b):
    s, a = amount(100, 90000)
    sub, sh, d = pick(SUBS), pick(SHOPS), date()
    emo = pick(["", "", " 🔔", " ✅", " ⚠️", " 📲", " 🎉"])
    subject, body = pick([
        # security and access
        ("Login alert", f"You logged in to {b} net banking on {d}. If this wasn't you, change your password now."),
        ("Password changed", f"Your mobile banking password was changed successfully on {d}."),
        ("OTP", f"{R.randint(100000, 999999)} is your OTP for {pick(['net banking login', 'password reset', 'adding a payee', 'card PIN change'])}. Valid 5 min. Never share it."),
        ("OTP for transaction", f"{R.randint(100000, 999999)} is the OTP for txn of {a} at {sh} on {card()}. Do not share."),
        ("New device registered", f"A new device was registered for {b} mobile banking on {d}."),
        ("Beware of fraud" + emo, "Bank staff will never ask for your OTP, PIN or CVV. Report suspicious calls."),
        ("Is that call from us?", f"Calls from {b} come only from our official numbers. Hang up if unsure."),
        ("Payee added", f"{pick(PEOPLE)} was added as a beneficiary to {acct()} on {d}. Transfers allowed after 30 minutes."),
        # service and account changes
        ("Scheduled maintenance" + emo, f"Some services will be unavailable on {d} from 00:30 to 04:30 due to system upgrade."),
        ("Service downtime", f"UPI and IMPS may be slow on {d} between 1 AM and 3 AM. We regret the inconvenience."),
        ("Card limit updated", f"The {pick(['online', 'ATM', 'contactless', 'international'])} limit on your {card()} was changed as requested."),
        ("Card settings changed", f"{pick(['International', 'Online', 'Contactless'])} usage on your {card()} has been {pick(['enabled', 'disabled'])}."),
        ("Card blocked", f"Your {card()} has been blocked as requested. A replacement can be ordered in the app."),
        ("New card dispatched", f"Your new {card()} has been dispatched and will reach you in 5-7 days."),
        ("UPI registration", f"Your {b} account was registered on a UPI app on {d}. Not you? Call us."),
        ("Your UPI ID changed" + emo, f"Your UPI ID is now {pick(PEOPLE).split()[0].lower()}@{b.split()[0].lower()}. Old ID will stop working soon."),
        ("Update your email", "Add your email ID to get transaction alerts and statements by email."),
        ("KYC update due", f"Please update your KYC by {d} to avoid restrictions on your account."),
        ("Nominee", f"Add a nominee to your {acct()} in two minutes in the app."),
        ("Address updated", f"Your communication address for {acct()} was updated on {d}."),
        ("Mandate cancelled", f"Your e-mandate for {sub} on {acct()} has been cancelled as requested."),
        ("Mandate registered", f"E-mandate for {sub} up to {a} registered on {acct()}. Frequency monthly."),
        ("Upcoming autopay", f"Your AutoPay of {a} for {sub} will be debited on {d}. Keep sufficient balance."),
        # statements and documents
        ("Statement ready", f"Your {card(True)} statement is ready. Total due {a}, min due {amount(100, 2000)[1]}, due by {d}."),
        ("Account statement", f"Your account statement for {acct()} for {pick(['Oct', 'Nov', 'Dec'])} 2026 is attached. Password: your customer ID."),
        ("Tax statement", f"Your annual interest certificate / Form 16A for FY 2025-26 for {acct()} is attached."),
        ("Statements by email only", "From next month, combined statements will no longer be sent. Individual statements continue as usual."),
        ("Payment reminder", f"{a} is due on {card(True)} by {d}. Pay now to avoid late charges."),
        ("Credit limit", f"Your credit limit on {card(True)} is now {a}. Available limit {amount(1000, 90000)[1]}."),
        ("Reward points", f"You earned {R.randint(10, 5000)} points this month on {card(True)}. Total {R.randint(100, 90000)} points."),
        ("Points expiring", f"{R.randint(100, 9000)} reward points on {card(True)} expire on {d}. Redeem now."),
        ("Balance", f"Available balance in {acct()} is {a} as on {d}."),
        # policy changes
        ("Revision in charges", f"From {d}, charges on {pick(['SMS alerts', 'cash deposits', 'cheque books', 'debit cards', 'minimum balance'])} will change. See the revised schedule."),
        ("Important: changes to your card benefits", f"From {d}, reward rates on {pick(['fuel', 'rent', 'wallet loads', 'utilities'])} spends on {card(True)} will be revised."),
        ("Interest rate update", f"Savings account interest will be {R.randint(2, 7)}.{R.choice([0, 25, 5, 75])}% p.a. from {d}."),
        ("Transaction alerts by email", f"From {d}, alerts for transactions up to {amount(200, 1000)[1]} will be sent by email only."),
        # adverts and surveys
        ("Pre-approved offer" + emo, f"A pre-approved personal loan of up to {a} is waiting for you. Apply in 2 minutes."),
        ("Invest smarter" + emo, f"Open a fixed deposit at {R.randint(6, 8)}.{R.choice([0, 5])}% or invest in {pick(['government bonds', 'mutual funds', 'gold', 'NPS'])} from the app."),
        ("Shop and save" + emo, f"Get {R.randint(5, 20)}% off up to {a} at {sh} with {b} cards. T&C apply."),
        ("Upgrade your card", f"You are eligible for a lifetime-free upgrade of your {card(True)}."),
        ("We value your feedback", f"How was your last visit to our branch? Take a 1-minute survey."),
        ("Tell us how we did" + emo, "Rate your recent experience with customer care. Your opinion helps us improve."),
        ("Deposit cheques from your phone" + emo, "Scan and deposit cheques in the app; no branch visit needed."),
        ("Safer cheques", "Use Positive Pay: confirm cheque details in the app before presenting high-value cheques."),
        ("Be careful with gaming apps", "Online gaming credit offers can trap you in debt. Borrow responsibly."),
    ])
    if R.random() < .5:
        return "", "", f"{subject}\n{pick(['Dear Customer,', 'Dear Valued Customer,', 'Hello,', ''])} {body} {pick(['Warm regards, ' + b, 'Team ' + b, 'Thank you for banking with us.', ''])}".strip()
    return "", "", body


def fee(b):
    s, a = amount(10, 3000)
    return a, s, pick([
        f"{a} debited from {acct()} towards SMS alert charges for {pick(['Oct', 'Nov', 'Dec'])} 2026.",
        f"Annual fee of {a} plus GST charged to your {card(True)} on {date()}.",
        f"Late payment charge of {a} levied on {card(True)}.",
        f"{a} charged as finance charges on {card(True)} for the billing cycle.",
        f"Forex markup fee of {a} applied on your international txn on {card()}.",
        f"{a} debited from {acct()} as non-maintenance of minimum balance charges.",
        f"ATM withdrawal charges of {a} debited from {acct()} on {date()}.",
        f"GST of {a} charged on fee for {card(True)}.",
        f"Debit card annual maintenance charge {a} debited from {acct()}.",
    ])


CODES = ["YESB", "SBIN", "UTIB", "HDFC", "ICIC", "KKBK", "PPIW", "AIRP", "UBIN", "IOBA", "JIOP", "KVBL", "BARB"]


def row(t):
    """A bank statement row's description (the narration column), with its direction."""
    who = pick(SHOPS + PEOPLE)[:16]
    r = str(R.randint(10**11, 10**12 - 1))
    upi = f"UPI/{who}/{pick(CODES)}/{r}/{pick(['UPI', 'Sent using', 'Pay', 'NA', 'Payment'])}"
    m = {
        "payment": [(upi, 1), (f"PCD/{R.randint(1000, 9999)}/{pick(SHOPS)}", 1), (f"POS {pick(SHOPS)} {r}", 1),
                    (f"IMPS/P2A/{r}/{who}", 1), (f"NEFT DR-{pick(CODES)}0001234-{who}", 1), (f"ATM WDL {r} {pick(['HYD', 'BLR', 'MUM'])}", 1)],
        "money_in": [(upi, 0), (f"MB:SENT FT {pick(PEOPLE)} {r}", 0), (f"NEFT CR-{pick(CODES)}0000001-{pick(PEOPLE)}", 0),
                     (f"IMPS/P2A/{r}/{who}", 0), (f"SALARY {pick(['ACME TECH', 'INFOSYS', 'TCS'])} {pick(['NOV', 'DEC'])}", 0),
                     ("INT.PD:01-10-2026 TO 31-12-2026", 0), (f"BY TRANSFER-{pick(PEOPLE)}", 0)],
        "refund": [(f"VISA-REFUND/{R.randint(100000, 999999)}/{r}/{pick(SHOPS)}", 0), (f"UPICRADJ_{r}", 0),
                   (f"REV-UPI/{who}/{r}", 0), (f"REFUND {pick(SHOPS)} {r}", 0), (f"UPI/{pick(SHOPS)}/{pick(CODES)}/{r}/Refund", 0),
                   (f"PCD REV/{R.randint(1000, 9999)}/{pick(SHOPS)}", 0)],
        "hold": [(f"UPI/{pick(['Google Play', 'Netflix', 'Apple'])}/{pick(CODES)}/{r}/MandateExecu", 1),
                 (f"PCD/{R.randint(1000, 9999)}/{pick(['GOOGLE', 'APPLE', 'AWS'])} VERIFY", 1)],
        "fee": [(f"CHRG:SMS ALERT FEE FOR THE MONTH OF {pick(['OCT', 'NOV', 'DEC'])}26", 1),
                (f"CHRG: DCC FEE FOR {R.randint(1000, 9999)} ECOM TXN", 1), ("MIN BAL CHRG", 1),
                (f"ATM TXN CHRG {r}", 1), ("DEBIT CARD ANNUAL FEE", 1), ("GST ON CHRG", 1)],
        "autopay": [(f"ACH D- {pick(SUBS)}-{r}", 1), (f"NACH DR {pick(SUBS)} {r}", 1),
                    (f"UPI/{pick(SUBS)}/{pick(CODES)}/{r}/AutoPay", 1), (f"SI {pick(SUBS)} {r}", 1)],
        "emi": [(f"ACH D- {pick(LENDERS)} EMI {r}", 1), (f"EMI {r} LOAN XX{R.randint(1000, 9999)}", 1),
                (f"NACH DR {pick(LENDERS)} {r}", 1)],
        "card_bill": [(f"UPI/CRED Club/{pick(CODES)}/{r}/CC payment", 1), (f"BIL/ONL/{r}/{pick(['HDFC CC', 'ICICI CC', 'SBI CARD'])}", 1),
                      (f"IB BILLPAY DR-{pick(['HDFC', 'AXIS', 'ICIC'])}CC-XX{R.randint(1000, 9999)}", 1)],
        "cashback": [(f"CASHBACK {pick(SHOPS)} {r}", 0), (f"UPI/{pick(['Google Pay', 'PhonePe', 'Paytm'])}/{pick(CODES)}/{r}/Cashback", 0),
                     (f"REWARD CREDIT {r}", 0)],
    }.get(t)
    if not m:
        return None
    desc, out = pick(m)
    return f"Statement row, {'withdrawal' if out else 'deposit'}: {desc}"


MAKERS = {"payment": payment, "money_in": money_in, "refund": refund, "hold": hold, "card_bill": card_bill,
          "emi": emi, "autopay": autopay, "cashback": cashback, "declined": declined, "fee": fee, "notice": notice}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--n", type=int, default=4000)
    a = ap.parse_args()
    out, seen = [], set()
    while len(out) < a.n:
        t = pick(list(MAKERS))
        bank, _ = pick(BANKS)
        _, amt, body = MAKERS[t](bank)
        text = (greet() + body + tail(bank)).strip()
        if t != "notice" and R.random() < .25:
            text = pick({"payment": ["Transaction alert", "Debit alert", "Card transaction successful", "UPI payment successful"],
                         "money_in": ["Credit alert", "Money received", "Your account is credited"],
                         "refund": ["Refund processed", "Transaction reversal", "Amount credited back"],
                         "hold": ["Card verification", "Mandate verification charge"],
                         "card_bill": ["Payment received", "Credit card payment successful"],
                         "emi": ["EMI debited", "EMI conversion successful"],
                         "autopay": ["Recurring payment processed", "AutoPay successful", "Standing instruction executed"],
                         "cashback": ["Cashback credited", "You saved with offers"],
                         "declined": ["Transaction declined", "Transaction failed", "Payment unsuccessful"],
                         "fee": ["Charges debited", "Fee levied on your account"]}[t]) + "\n" + text
        if R.random() < .3 and (r := row(t)):
            text, amt = r, ""
        if text not in seen:
            seen.add(text)
            out.append({"type": t, "amount": amt, "text": text, "bank": bank})
    p = Path.home() / "clutch-bench" / "gen.jsonl"
    p.write_text("".join(json.dumps(r) + "\n" for r in out))
    print(f"{len(out)} messages → {p}")


if __name__ == "__main__":
    main()
