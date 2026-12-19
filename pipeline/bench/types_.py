"""The event types every model is scored on (one place, shared by teacher, models and scoring)."""

TYPES = {
    "payment": "money was paid out for a purchase or sent to a person or shop (UPI, card, net banking, IMPS/NEFT). Not a bill payment, EMI or recurring payment.",
    "money_in": "money was received in the account: from a person, salary, interest, an IMPS/NEFT/UPI credit. Not a refund or cashback.",
    "refund": "money came back for an earlier purchase: a merchant refund, a reversed or failed transaction credited back.",
    "hold": "a small temporary charge (₹1 to ₹5) to verify a card or register an autopay mandate, which the message says will be reversed or released.",
    "card_bill": "a credit card bill was paid: either the bank account debit towards a credit card, or the card saying a payment was received.",
    "emi": "an EMI instalment: a loan EMI debited, a card EMI billed, or a purchase converted into EMIs.",
    "autopay": "a recurring payment ran automatically: standing instruction, e-mandate, UPI AutoPay, NACH/ACH for a subscription, premium or bill.",
    "cashback": "the customer got money off or back as a reward: cashback credited, instant discount, coupon or offer credit.",
    "declined": "a transaction failed or was declined, so no money moved.",
    "fee": "the bank charged a fee or charge: SMS alert fee, annual or late fee, interest, GST, forex/DCC markup, ATM or minimum-balance charge.",
    "notice": "no money moved: an OTP, statement ready, payment due reminder, limit change, reward points, offer or advert, mandate registered, policy or service notice.",
}
