# Clutch design system: "a bank statement, not a casino"

People will act on Clutch with their money. The UI has one job besides being usable: **earn trust
at a glance**. Trust comes from restraint, precision and showing your working, not from decoration.
If a screen looks like a generic AI dashboard template, it has failed, however pretty it is.

Read `tokens.json` alongside this file. Look at `reference/` (screenshots of real apps) before
designing any screen.

---

## 1. Principles

1. **Information first, decoration last.** Hierarchy comes from type size, weight and spacing, not from boxes, colours or icons.
2. **Native Android.** Use Material 3 structure (top app bar, navigation bar, bottom sheets, system back, ripple). Apps that feel native feel safe. Restyle Material components with our tokens; don't invent new patterns.
3. **Show the working.** Every rupee figure can be tapped to open "How we worked this out", line by line, with "Checked 2h ago" and a source link. This is our most important trust feature, so design it as a first-class component.
4. **One focal point per screen.** One number or one action is the hero. Everything else is quiet.
5. **Calm colour.** About 90% neutrals. Colour carries meaning (saved, lost, needs attention), never mood.
6. **Real content only.** Realistic Indian names, real bank and card names, ₹ with Indian grouping (₹1,24,999), dates like "12 Dec". No lorem ipsum, "John Doe" or round fake numbers like ₹10,000 everywhere.

## 2. Banned: these make a UI look AI-generated

- Gradients of any kind (backgrounds, buttons, cards, text). Glassmorphism, blur, glow, neon.
- Purple, or any colour outside `tokens.json`.
- Wrapping every section in a rounded card. **Cards in cards.**
- A coloured circle or square behind every icon ("icon tiles").
- Pill chips and badges sprinkled everywhere. At most one status badge per row.
- Giant hero-number cards stacked on every screen.
- Emoji, sparkles ✨, "AI-powered", "smart", "magic", exclamation marks.
- Illustrations of people, 3D blobs, abstract waves, decorative patterns.
- Drop shadows deeper than elevation level 1. Borders and shadows together on the same element.
- Centring everything. Left-align text and lists, right-align amounts.
- More than two type families. More than four type sizes on one screen.
- Placeholder bank logos made up by you. Use the bank name in text plus a 4px colour bar in the bank's brand colour (see `tokens.json` → `bankAccents`) until we have licensed logos.

## 3. Layout

- 8-pt grid. Screen margin 20. Gap between sections 24–32, within a section 8–12.
- **Default container is a list with hairline dividers on the page background**, not a card.
  Use a raised surface (white on warm-paper background, radius 16, hairline border, no shadow) only for
  the ONE thing the screen is about (for example the suggestion on Pay).
- Amounts are right-aligned in lists and use tabular figures so they line up.
- Touch targets ≥ 48dp. Bottom actions sit in a 16-padded bottom bar above the gesture area.
- Line length ≤ 40 characters for body copy in cards; wrap reasons at 2 lines.

## 4. Type

| Role | Font | Size/line | Weight | Use |
|---|---|---|---|---|
| hero | Poppins | 34/40 | 600 | The ONE number on a screen (₹ saved, amount being paid) |
| title | Poppins | 22/28 | 600 | Screen titles, sheet titles |
| section | Inter | 15/20 | 600 | Section labels ("Today's best card") |
| body | Inter | 15/22 | 400 | Everything else |
| bodyStrong | Inter | 15/22 | 500 | Card names, merchant names |
| caption | Inter | 13/18 | 400 | Secondary lines, timestamps |
| micro | Inter | 12/16 | 500 | Badges, chart labels. Never smaller. |

- Poppins matches the logo. Use it only for `hero` and `title`. Bundle both fonts in `app/assets/fonts` (OFL); no runtime font downloads.
- All numbers use `FontFeature.tabularFigures()`.
- Sentence case everywhere. No ALL CAPS except 2–3 letter tokens (UPI, EMI).

## 5. Colour (exact values in `tokens.json`)

- **Ink navy** `#0F1A33` is text. **Brand navy** `#15213D` is the primary button, the app bar on brand moments, and the dark-mode base.
- **Brand orange** `#F2A33A` belongs to the logo, the Scan button and "needs your attention". Never orange text on light backgrounds (fails contrast). Never more than one orange element per screen besides Scan.
- **Teal** `#2EC4B6` is the logo dot only. Decorative, never text.
- **Positive** `#0B7A55`: money saved, "on track". **Negative** `#B42318`: fees, money lost, overdue. **Warning** text `#8A4F05` on `#FDF3E1`.
- Light theme: background warm paper `#F8F7F3`, surfaces `#FFFFFF`, hairlines `#E4E1D8`. Dark theme in tokens.
- Contrast: body text ≥ 4.5:1, large text ≥ 3:1. Check every pair you introduce.

## 6. Icons

One set only: **Material Symbols Rounded**, weight 400, optical size 24, ink-coloured. Never filled-and-coloured.
Icon + text, never icon alone (except back/close with a tooltip and semantics label).

## 7. Motion and feedback

- 150–250 ms, standard easing, no bounce, no confetti.
- The suggestion card fades and rises 8px when it appears; amounts cross-fade on change.
- Haptic tick on "Paid with …" confirmation. The savings counter counts up once, over 600 ms.
- Skeletons match the final layout. No spinners except inside buttons.

## 8. Signature components (build these first, in `app/lib/ui/components/`)

1. `SuggestionPanel`: best method, ₹ saved (positive colour, hero size), 2-line reason, "How we worked this out" link, last-checked time. The only raised surface on Pay.
2. `MethodRow`: bank accent bar + card name + last 4 + right-aligned ₹ + optional "why not" caption.
3. `WorkingSheet`: bottom sheet that shows the calculation as a receipt: each line + ₹, a rule, the total, the sources.
4. `ProgressLine`: thin 4px track, label left, "₹37,500 to go · 18 days" right, caption below ("On track at your pace").
5. `AmountField`: large tabular ₹ input with an Indian-grouping formatter and a numeric keypad.
6. `AlertRow`: one-line title, caption, single text action. Severity as a 4px left accent dot, not a coloured box.
7. `Money`: text widget that formats paise → ₹ with sign + colour semantics.

## 9. Screens (order of build)

Pay → Confirm sheet → Home → Bank change → Add card flow → Card detail → Offers + Offer detail → Wallet →
Insights → Alerts → Settings → Onboarding → Android widgets (2×2, 4×2, 4×4) → empty/offline/error states for each.

## 10. Self-review checklist (run on every screenshot before committing)

- [ ] Could this be mistaken for a generic AI template? If yes, remove the box, the badge or the colour that makes it so.
- [ ] One focal point? Squint: does exactly one thing stand out?
- [ ] Every ₹ figure tappable to its working, with a "checked" time?
- [ ] Any banned item from section 2?
- [ ] Only token colours, ≤ 4 type sizes, tabular amounts, Indian grouping?
- [ ] Copy specific and plain? ("Use HDFC Millennia. Saves ₹1,487.")
- [ ] Works at 360dp wide and with font scale 1.3?
- [ ] Dark theme checked?
