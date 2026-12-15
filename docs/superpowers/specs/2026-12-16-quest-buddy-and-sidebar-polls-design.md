# Quest Buddy and sidebar polls: design

Branch: `landing-glass-redesign` (front end only).

## Why

Mujtaba wants SideQuest to feel friendly and to catch people's attention, with
a small character inspired by a dot-figure animation they liked (a figure made
of dots that waves, crouches, and turns into a spinning ring). Polls should be
quicker to reach from the sidebar. The team reviews the branch before anything
goes to master.

## Goals

- **Quest Buddy**: a small figure of about 10 dots, in SideQuest lime. It is
  our own drawing, not a copy of the reference site.
  - **Welcome**: after you log in, on the first page you land on, it waves
    hello with "Welcome back, <name>!".
  - **Friendly waves**: on the other pages inside the app, it gives a short
    friendly wave once when the page opens, then stands still.
  - **Bye**: when you click Log out, it waves goodbye with "See you soon!" for
    about 1.5 seconds, then the logout goes ahead as normal.
- **Sidebar polls**: inside an event, the sidebar gets **Polls**, which jumps
  to the polls panel on the event dashboard, and **+ New poll**, the existing
  new-poll page.
- **A list of recommended small features** for the team, using Higgsfield,
  Google AI Studio (Gemini) and the superpowers workflow.
- **Testing**: the full test suite, plus a walk-through as a user (organizer
  and guest) on desktop and phone, in light and dark mode, with screenshots and
  every bug found fixed.

## Non-goals

- Nothing on the login or sign-up pages, and nothing on the public landing
  page.
- No back-end changes: no controllers, models, routes, migrations, or
  SideKick's name and AI behaviour. Gemini inside the app stays a
  recommendation.
- No Higgsfield generation for the Buddy, so no credits are spent.

## Anti-goals

- It must never get in the way. It plays once, doesn't loop forever, doesn't
  cover buttons, and doesn't block clicks.
- Logout must still work if JavaScript fails. The bye animation only delays a
  working logout; it never replaces it.

## Approaches

1. **Dots drawn in the page, animated by the stylesheet, with a small Stimulus
   controller for timing.** Chosen. It is tiny, sharp at any size, follows
   light and dark mode, and needs no new libraries.
2. Hand-written JavaScript animation of every dot. Smoother sequencing, but
   much more code to keep working.
3. A Higgsfield video of a waving character. It looks richer, but it spends
   credits, blurs when scaled, ignores the theme, and adds weight to every
   page.

## Design

- **Partial** `shared/_quest_buddy.html.erb`: an inline SVG of circles (head,
  shoulders, elbows, hands, hips, feet) and a short speech bubble. Locals:
  `mood` (`welcome`, `wave` or `bye`) and the message.
- **Where it shows**:
  - Desktop: in the sidebar, above the Theme switch.
  - Phones: a small version in the top bar.
- **Welcome detection**: the first app page after a login. A Stimulus
  controller sets a `sessionStorage` flag on the first page, so the welcome
  plays once per sign-in. A new browser tab counts as a new visit. Later
  pages get the friendly wave.
- **Bye**: a Stimulus action on the Log out link. It stops the click, shows
  the Buddy waving bye in a small overlay, then sends the same Turbo
  `DELETE` logout after about 1.5 seconds. If JavaScript is off, the link
  logs out as it does today.
- **Motion**: CSS keyframes animate the arm dots (wave), the body (a small
  bounce), and the bubble (pop in). Reduced motion shows a still figure and
  the bubble with no movement.
- **Styles** live in `components/_quest_buddy.scss`, using the existing glass
  variables.
- **Sidebar polls**: two `sidebar_link`s under "This event". Polls goes to
  `event_path(@event, anchor: "polls")`, which needs an `id="polls"` on the
  polls panel. New poll goes to `new_event_poll_path(@event)`. They follow the dashboard's own rules. Open
  events always show the polls panel, so they get both links. Finalized events
  show it only when there are polls, so they get **Polls** only then, and never
  **+ New poll**, because voting is closed.

## Left to the builder

- Exact dot positions, timings and colours.
- The wording of the friendly lines on other pages. Short, one line, and never
  more than one bubble at a time.
