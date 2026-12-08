# 20 everyday payments and the right card

Worked out by hand from the banks' rules, then compared with the engine on the card data the app ships
(`packages/clutch_engine/test/situations_test.dart`, runs with every check). "You get" is rewards only; progress towards a milestone
or fee waiver comes on top. Date used: 13 January 2027, after the December offers.

| # | Payment | Cards held | Right card | You get | Why |
|---|---|---|---|---|---|
| 1 | Swiggy ₹600 | HDFC Swiggy, SBI Cashback, Amazon Pay ICICI | HDFC Swiggy | ₹60 | 10% on Swiggy |
| 2 | Swiggy ₹200 | the same | SBI Cashback | ₹10 | The 10% starts at ₹249; SBI gives 5% online |
| 3 | Amazon ₹3,000, Prime member | Amazon Pay ICICI, HSBC Live+ | Amazon Pay ICICI | ₹150 | 5% with Prime |
| 4 | Amazon ₹3,000, no Prime | Amazon Pay ICICI, SBI Cashback | SBI Cashback | ₹150 | Without Prime the Amazon card gives 3% |
| 5 | Supermarket ₹2,500 | HSBC Live+, SBI Cashback | HSBC Live+ | ₹250 | 10% on groceries |
| 6 | The same, after ₹12,000 of groceries | HSBC Live+, Axis ACE | Axis ACE | ₹37.50 | HSBC's ₹1,200 limit is used up |
| 7 | Electricity ₹1,850 | HSBC Live+, SBI Cashback | HSBC Live+ | ₹185 | SBI gives nothing on bills |
| 8 | Electricity ₹2,000 | Amazon Pay ICICI, IDFC Classic | IDFC Classic | ₹2.50 | ICICI gives nothing on a direct bill payment |
| 9 | BPCL pump ₹2,000 | SBI BPCL Octane, HDFC Swiggy | BPCL Octane | ₹125 | 25 points per ₹100 |
| 10 | Jewellery ₹20,000 | HDFC Millennia, Axis ACE, SBI Cashback | HDFC Millennia | ₹200 | The other two exclude jewellery |
| 11 | Rent ₹20,000 | SBI Cashback, Axis ACE, bank account | Bank account | ₹0 | Both cards charge a fee on rent |
| 12 | Shop QR ₹600 | Axis MY Zone RuPay, SBI Cashback, bank account | MY Zone RuPay | ₹2.40 | Only a RuPay credit card works on UPI |
| 13 | A person's QR ₹600 | Axis MY Zone RuPay, bank account | Bank account | ₹0 | Credit cards can't pay people on UPI |
| 14 | Restaurant ₹2,000 | BPCL Octane, IDFC Classic, Axis ACE | BPCL Octane | ₹50 | 10 points per ₹100 on dining |
| 15 | Myntra ₹3,000 | Axis Flipkart, SBI Cashback | Axis Flipkart | ₹225 | 7.5% on Myntra |
| 16 | Flipkart ₹3,000 | Axis Flipkart, Amazon Pay ICICI | Axis Flipkart | ₹150 | 5% on Flipkart |
| 17 | Uber ₹400 | HDFC Millennia, Axis Flipkart | HDFC Millennia | ₹20 | 5% against 4% |
| 18 | Clothes online ₹4,000, after ₹40,000 online | SBI Cashback, Axis ACE | Axis ACE | ₹60 | SBI's ₹2,000 limit is used up |
| 19 | Train ticket ₹2,000 | SBI Cashback, Axis ACE | Axis ACE | ₹30 | SBI excludes railways |
| 20 | Clothes ₹600, Amex ₹500 short of its fee waiver | Amex MRCC, HSBC Live+ | Amex | ₹4,504 | It saves the ₹4,500 fee (your example) |

## One disagreement, for the founder to decide

Number 8 with **SBI Cashback added**: IDFC gives ₹2.50 now. SBI gives nothing now, but the bill moves it ₹4.99 closer to its fee waiver.
The engine picks SBI, even for a new user whose spending it hasn't seen. By hand I'd pick IDFC: ₹2.50 is certain, the waiver isn't.
The amounts are small. Earlier tries at changing how near-targets count lost money in the simulation (`funding-readiness.md` B1c), so it stays for now.
