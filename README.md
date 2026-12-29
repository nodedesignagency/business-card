# Business card

A digital business card for iPhone: one printed badge, hanging from the top of the phone on a woven strap.

- **It makes an entrance.** The strap drops in with the card folded flat, and the card opens towards you, swings past and settles. Come back to the app and it gives a small swing.
- **It hangs.** Tilt the phone and the card swings towards real gravity. Drag it, throw it, let it settle.
- **It turns over.** Tap it, or flick it sideways, and the strap twists as it spins round. The back has a QR code that saves the contact, plus email, phone, website and sharing.
- **It catches the light.** The laminate sheen and the foil seal move with the angle of the card.

The one button, **Share card by link**, sends the address in `cardLink` through the share sheet.

## Run it

Open `BusinessCard.xcodeproj` in Xcode 16 or later and run on iOS 17 or later. To run on your own iPhone, choose your team and a bundle identifier under Signing & Capabilities. Hanging by gravity needs a real phone; in the Simulator, drag the card.

## Make it yours

- **Details:** `BusinessCard/Model/Profile.swift`. The ones in there are samples, including `cardLink`: set it to the page where your card lives online.
- **Photo:** replace `portrait.png` in `BusinessCard/Assets.xcassets/Portrait.imageset` with a waist-up cut-out of yourself on a transparent background, about 990 by 1140 pixels, with your head near the top. Any photo works: the app turns it into the halftone print itself. The one in there is a generated stand-in, not a real person.
- **Colours:** the two inks, the card stock and the wall are at the top of `BusinessCard/Card/Ink.swift`.

Fonts are League Gothic and Host Grotesk, both under the SIL Open Font License (see `BusinessCard/Fonts`).
