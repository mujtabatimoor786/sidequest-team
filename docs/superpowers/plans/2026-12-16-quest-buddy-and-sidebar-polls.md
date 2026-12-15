# Quest Buddy and Sidebar Polls Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a friendly dot-figure "Quest Buddy" that waves welcome, gives friendly waves and waves bye on logout, plus Polls links in the event sidebar.

**Architecture:**
- An inline-SVG partial is rendered in the signed-in layout's sidebar and top bar.
- CSS keyframes animate it.
- One Stimulus controller (`quest_buddy`) picks welcome or wave per page, and plays bye before logging out.
- The sidebar gets two `sidebar_link`s.

**Tech Stack:** Rails 8.1 views (ERB), Sprockets SCSS, Stimulus via importmap (`eagerLoadControllersFrom`), Minitest request tests with `assert_select`, a Playwright-core script for browser checks.

**Spec:** `docs/superpowers/specs/2026-12-16-quest-buddy-and-sidebar-polls-design.md`

## Global Constraints

- Front end only: no controllers, models, routes, migrations, or SideKick name and AI behaviour.
- The Buddy never appears on login, sign-up, password pages, guest pages or the public landing page. It only appears in the signed-in app layout.
- It plays once per page and doesn't loop. It never blocks clicks (`pointer-events: none` except on the bubble). Reduced motion shows it still.
- Logout must work with JavaScript off. The Log out link stays `data-turbo-method="delete"` to `destroy_user_session_path`.
- Copy: "Welcome back, <name>!", friendly lines one short line each, bye "See you soon!".
- No Higgsfield generation.

## Review Focus

1. **A user with no name**: the welcome falls back to the same display name the sidebar uses (`display_name`), so it never shows "Welcome back, !".
2. **Double-clicking Log out**: the second click must not queue a second logout or freeze the overlay. Guard with a `leaving` flag.
3. **Turbo navigation**: Buddy elements with `data-turbo-permanent` would not replay. Don't make them permanent, so each visit replays the wave.
4. **Phone layout**: the sidebar is offcanvas, so the top-bar Buddy must fit beside the ☰, logo and SideKick button at 390px without sideways overflow.
5. **A finalized event with no polls**: there's no polls panel, so the "Polls" link must not point to a missing `#polls` anchor.

---

### Task 1: Sidebar poll links

**Files:**
- Modify: `app/views/shared/_sidebar.html.erb` (inside the `own_event?` block, after the SideKick link)
- Modify: `app/views/events/_polls_panel.html.erb:2` (add `id="polls"` to the `section`)
- Create: `app/views/shared/icons/_vote.html.erb` (a 16px stroke icon in the same format as `_pencil`)
- Test: `test/controllers/events_controller_test.rb`

**Interfaces:**
- Consumes: `sidebar_link(label, path, icon:)` and `own_event?(event)` from `ApplicationHelper`.
- Produces: links with hrefs `event_path(@event, anchor: "polls")` and `new_event_poll_path(@event)`.

- [ ] **Step 1: Write the failing tests**

  - `test "the sidebar links to polls and a new poll on an open event"`: sign in as the organizer, `get event_path(@event)`, then:
    - `assert_select "aside.sidebar a[href=?]", event_path(@event, anchor: "polls"), text: /Polls/`
    - `assert_select "aside.sidebar a[href=?]", new_event_poll_path(@event), text: /New poll/`
    - `assert_select "section#polls"`
  - `test "a finalized event links to polls only when it has some, and never to a new poll"`: finalize as in the existing finalized test, then:
    - `get` and assert the Polls link count is 0, and the New poll link count is 0.
    - Create a dates poll with 2 options, `get` again, and assert the Polls link count is 1, and the New poll link count is still 0.

- [ ] **Step 2: Run them to make sure they fail**

  Run: `bin/rails test test/controllers/events_controller_test.rb -n /polls/`
  Expected: 2 failures (the links are missing).

- [ ] **Step 3: Implement**

  - Show Polls when `!@event.final_plan? || @event.polls.any?`.
  - Show New poll when `!@event.final_plan?`.
  - Use `icon: "vote"` for both.

- [ ] **Step 4: Run them to make sure they pass**

  Same command. Expected: 0 failures.

- [ ] **Step 5: Commit** with the message `Sidebar: Polls and New poll links inside an event`.

### Task 2: Quest Buddy figure and styles

**Files:**
- Create: `app/views/shared/_quest_buddy.html.erb`
- Create: `app/assets/stylesheets/components/_quest_buddy.scss`, imported from `components/_index.scss` before `glass`
- Modify: `app/views/shared/_sidebar.html.erb`:
  - render the Buddy above `.sidebar-theme`, with `size: :large`
  - render it in the top bar after the logo, with `size: :small`
- Test: `test/integration/quest_buddy_test.rb`

**Interfaces:**
- Produces the partial `render "shared/quest_buddy", name: String, size: :large | :small`.
  - Root element: `<div class="quest-buddy quest-buddy--<size>" data-controller="quest-buddy" data-quest-buddy-name-value="<name>" data-quest-buddy-mood-value="wave">`.
  - Children:
    - `svg.quest-buddy__figure` (`aria-hidden="true"`), with circles grouped as `g.quest-buddy__body`, `g.quest-buddy__arm--left` and `g.quest-buddy__arm--right`
    - `p.quest-buddy__bubble` with `role="status"` and `data-quest-buddy-target="bubble"`
  - The bubble is empty in the HTML. The controller fills it.
- CSS states, set on the root by the controller: `.is-welcome`, `.is-wave`, `.is-bye`.
  - `.is-welcome`: the right arm waves 3 times, the body bounces, the bubble pops in.
  - `.is-wave`: the right arm waves once.
  - `.is-bye`: both arms wave.

- [ ] **Step 1: Write the failing tests**

  Use `create_organizer` and `sign_in`.
  - `test "the buddy is on app pages"`: `get groups_path`, then:
    - `assert_select "aside.sidebar .quest-buddy[data-controller=quest-buddy]"`
    - `assert_select "header.app-topbar .quest-buddy--small"`
    - `assert_select ".quest-buddy svg[aria-hidden=true] circle", minimum: 10`
  - `test "the buddy is not on the login, sign-up or landing pages"`: sign out, `get new_user_session_path`, `get new_user_registration_path` and `get root_path`, each with `assert_select ".quest-buddy", count: 0`.
  - `test "the buddy greets by display name, falling back when the user has no name"`: `@user.update_column(:name, nil)`, `get groups_path`, then `assert_select ".quest-buddy[data-quest-buddy-name-value=?]", "Organizer"`. That's the capitalised part of `organizer@example.com` before the `@`, the same rule as the sidebar.

- [ ] **Step 2: Run them to make sure they fail**

  Run: `bin/rails test test/integration/quest_buddy_test.rb`
  Expected: failures (no `.quest-buddy`).

- [ ] **Step 3: Implement the partial and styles**

  - **Figure**: 10 dots in a 40×56 viewBox, placed as:
    - head (20,6)
    - shoulders (12,16) and (28,16)
    - elbows (8,26) and (32,24)
    - hands (6,36) and (34,10)
    - hips (15,36) and (25,36)
    - feet (13,52) and (27,52)

    That's 11 circles, which is fine because the test only asks for at least 10.
  - **Wave**: the right arm group's `transform-origin` is the right shoulder, and it rotates about −25° to 15°.
  - **Fill**: `var(--sq-focus)`.
  - **Bubble**: a glass pill using `@include sq-glass(var(--sq-glass-strong), 12px)`.
  - **Sizes**: `:small` hides the bubble and makes the figure 1.5rem tall.
  - **Reduced motion**: `animation: none`, and the bubble shows with no movement.
  - **Bye overlay**: `.quest-buddy-farewell`, fixed and centred, with a large figure plus "See you soon!" and a glass backdrop. Its `z-index` sits above the offcanvas.

  Extract `display_name` in `_sidebar.html.erb` above both renders so they share it.

- [ ] **Step 4: Run them to make sure they pass**

  Same command, plus `bin/rails test test/controllers` (the sidebar markup changed).
  Expected: 0 failures.

- [ ] **Step 5: Commit** with the message `Quest Buddy: a dot figure in the sidebar and top bar`.

### Task 3: Buddy behaviour (welcome, friendly waves, bye)

**Files:**
- Create: `app/javascript/controllers/quest_buddy_controller.js`
- Modify: `app/views/shared/_sidebar.html.erb`. The Log out link gets `data: { turbo_method: :delete, action: "quest-buddy#farewell" }`, and the sidebar Buddy's controller element must wrap that link. Put `data-controller="quest-buddy"` on the `aside` and pass `controller: false` to the partial for the inner figures. Alternatively, use a separate `quest-buddy-farewell` action registered on `document`. Pick the first.
- Test: `/tmp/claude-1000/s/747139508530/scratchpad/buddy.js` (a Playwright browser check, not committed)

**Interfaces:**
- Consumes: the Task 2 markup (`.quest-buddy`, the `bubble` target, the `.is-*` classes). Partial local `controller: true | false`, default `true`.
- Produces: the Stimulus controller `quest-buddy`, with:
  - values: `name: String`
  - targets: `bubble`, `figure` (the `.quest-buddy` elements inside it)
  - actions: `farewell(event)`
  - `sessionStorage` key `sq-buddy-welcomed`

Behaviour:
- `connect()`:
  - if `sessionStorage["sq-buddy-welcomed"]` is missing: set it, add `.is-welcome` to every figure, and set the bubble to `Welcome back, ${name}!`
  - otherwise: add `.is-wave` and set the bubble to one line picked by `location.pathname`:
    - `/groups` → "Who's up for a quest?"
    - `/events/…/ai_chat` → "SideKick's got ideas!"
    - `/events/…` → "Nudge the quiet ones!"
    - `/users/edit` → "Looking good!"
    - anything else → "Hey there!"
  - Hide the bubble after 4s. Remove the classes on `animationend`.
- `farewell(event)`:
  - if `this.leaving`, return
  - set `this.leaving = true`, call `event.preventDefault()` and `event.stopImmediatePropagation()`
  - append the `.quest-buddy-farewell` overlay to `document.body`
  - after 1500ms (0ms with reduced motion), run `Turbo.fetch`-free logout: build and submit a form with `method=post`, `_method=delete` and the CSRF token from `meta[name=csrf-token]`, to the link's `href`
- Login clears the flag: Devise's `after_sign_in` isn't allowed (back end). Instead, `farewell` removes `sq-buddy-welcomed` before submitting, so the next login welcomes again. A new tab also welcomes, because `sessionStorage` is per tab.

- [ ] **Step 1: Write the browser check**

  Write `buddy.js`. Sign in on :3001, then:
  - the first page has `.quest-buddy.is-welcome`, and the bubble text matches `/^Welcome back, .+!$/`
  - navigate to an event page: `.is-wave`, and the bubble reads "Nudge the quiet ones!"
  - click Log out twice quickly: `.quest-buddy-farewell` is visible with "See you soon!", and within 3s the URL is the login or landing page and the sign-in form shows
  - sign in again: `.is-welcome` again
  - repeat with `reducedMotion: 'reduce'`: no running animations (`document.getAnimations().length === 0`), and logout still completes
  - repeat with `javaScriptEnabled: false`: clicking Log out isn't run by Turbo, so instead assert the link still has `data-turbo-method="delete"` and the `href` is `/users/sign_out`

- [ ] **Step 2: Run it to make sure it fails**

  Run: `node /tmp/claude-1000/s/747139508530/scratchpad/buddy.js`
  Expected: it fails at `.is-welcome`.

- [ ] **Step 3: Implement the controller and the sidebar wiring**

- [ ] **Step 4: Run it again, plus the full suite**

  - `node …/buddy.js`: all checks print ok.
  - `bin/rails test`: 0 failures. The 2 known `SuggestActivityToolTest` errors are allowed.

- [ ] **Step 5: Commit** with the message `Quest Buddy waves welcome, says hi on each page and bye on logout`.

### Task 4: User walk-through and fixes

**Files:** whatever the walk-through finds. Update `shoot.js` in the scratchpad to cover `new-poll` and the Buddy states.

- [ ] **Step 1:** Run `shoot.js` across desktop and phone, dark and light. Every page must return 200 with no H-overflow and no console errors. Review each screenshot as a user:
  - the organizer flow: groups → event → polls link → new poll → SideKick → profile → log out
  - the guest flow: invite → answers → poll response
- [ ] **Step 2:** Fix each problem found, keeping fixes front end only. Rerun. Add a request test for any bug in server-rendered markup.
- [ ] **Step 3:** `bin/rails test`, with the security review of the new diff (`git diff 2b608ee`).
- [ ] **Step 4: Commit** with the message `Walk-through fixes` (if there are any). Then report:
  - results
  - screenshots of the Buddy (welcome, wave, bye)
  - the feature recommendations (Higgsfield, Gemini, superpowers), grouped by effort, each marked front end or needs back end
