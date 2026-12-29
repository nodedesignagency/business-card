# Business card

A digital business card for iPhone, dealt as a hand of four playing cards. Like a court card, each one is double-ended: your end reads the right way up for you, the other end for the person across the table.

| Card | Your end | Their end |
| --- | --- | --- |
| ♥ Hello | You at work | You off the clock |
| ♦ Skills | Skills, scored 2 to 10 | What to hire you for |
| ♣ Where and when | Live clock in your city | House rules |
| ♠ Contact | Email, phone, website | Social profiles |

- **Throw** the top card in any direction to see the next one, or tap a suit to riffle to it.
- **Tap** a card to turn it around. Whichever portrait is upright wakes up.
- **Press** a card, or lean the phone, and it tilts, catches the light, and the eyes follow.
- **Hand it over** flips the card and builds a QR code of your contact. Lay the phone flat and the card turns to face the other person.
- **Share** sends the same contact as a `.vcf` file.

## Run it

Open `BusinessCard.xcodeproj` in Xcode 16 or later and run on iOS 17 or later. To run on your own iPhone, choose your team and a bundle identifier under Signing & Capabilities. Leaning needs a real phone; in the Simulator, tap the QR card to turn it.

## Make it yours

- **Words and links:** `BusinessCard/Model/Profile.swift`. The details in there are samples.
- **Colours:** `BusinessCard/Model/Suit.swift`.
- **Portraits:** the SVG layers in `BusinessCard/Assets.xcassets/Portrait`. The eyes are drawn in `Cards/PortraitEnd.swift`, so keep them lined up with the glasses if you redraw the head.

Every push builds the app and plays through it on a simulator. The screenshots and video are attached to the run under Actions.

Fonts are Dela Gothic One and Familjen Grotesk, both under the SIL Open Font License (see `BusinessCard/Fonts`).
