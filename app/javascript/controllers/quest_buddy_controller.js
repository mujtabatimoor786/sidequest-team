import { Controller } from "@hotwired/stimulus"

// The Quest Buddy (shared/_quest_buddy.html.erb). On each page it waves once:
// a welcome on the first page after logging in, a friendly hi after that.
// On Log out it waves bye for a moment, then logs out as usual.
const WELCOMED = "sq-buddy-welcomed" // holds the visit key of the sign-in already welcomed
const BYE_MS = 1500
const BUBBLE_MS = 4500

// Friendly lines by page; the first match wins.
const LINES = [
  [/^\/groups\/?$/, "Who's up for a quest?"],
  [/^\/events\/\d+\/ai_chat/, "SideKick's got ideas!"],
  [/^\/events\/\d+\/polls\/new/, "Ooh, a vote!"],
  [/^\/events\/\d+\/?$/, "Nudge the quiet ones!"],
  [/^\/users\/edit/, "Looking good!"]
]

export default class extends Controller {
  static targets = ["figure", "bubble"]
  static values = { name: String, visit: String }

  connect() {
    // A page restored by Back after logging out is an older visit: it must not
    // use up the next sign-in's welcome, so only a new visit key counts.
    const welcome = this.storage("get") !== this.visitValue
    if (welcome) this.storage("set")

    const message = welcome ? `Welcome back, ${this.nameValue}!` : this.lineFor(location.pathname)
    this.play(welcome ? "is-welcome" : "is-wave")
    this.say(message, welcome)
  }

  disconnect() {
    clearTimeout(this.bubbleTimer)
  }

  // data-action="quest-buddy#farewell" on the Log out link.
  farewell(event) {
    event.preventDefault()
    event.stopImmediatePropagation()
    if (this.leaving) return
    this.leaving = true

    const link = event.currentTarget
    this.storage("remove") // the next login gets a welcome again
    const overlay = this.farewellCard()
    document.body.append(overlay)
    // Back after logging out can restore this page from the browser's memory,
    // overlay and all: clear it so the page is usable again.
    window.addEventListener("pageshow", (shown) => {
      if (!shown.persisted) return
      overlay.remove()
      this.leaving = false
    }, { once: true })
    // Reduced motion: no waving, but the still card stays long enough to read.
    setTimeout(() => this.logOut(link.href), this.reducedMotion ? 900 : BYE_MS)
  }

  // Private

  play(mood) {
    this.figureTargets.forEach((figure) => {
      figure.classList.remove("is-welcome", "is-wave", "is-bye")
      void figure.offsetWidth // restart the animation on a revisit
      figure.classList.add(mood)
    })
  }

  say(message, welcome) {
    const bubbles = this.bubbleTargets.filter((b) => welcome || !("welcomeOnly" in b.dataset))
    bubbles.forEach((bubble) => {
      bubble.textContent = message
      requestAnimationFrame(() => bubble.classList.add("is-shown"))
    })
    clearTimeout(this.bubbleTimer)
    this.bubbleTimer = setTimeout(() => bubbles.forEach((b) => b.classList.remove("is-shown")), BUBBLE_MS)
  }

  lineFor(path) {
    const match = LINES.find(([pattern]) => pattern.test(path))
    return match ? match[1] : "Hey there!"
  }

  farewellCard() {
    const overlay = document.createElement("div")
    overlay.className = "quest-buddy-farewell"
    overlay.setAttribute("role", "status")

    const figure = this.figureTargets.find((f) => f.classList.contains("quest-buddy--large")) || this.figureTargets[0]
    const card = figure.cloneNode(true)
    card.removeAttribute("data-quest-buddy-target")
    card.querySelectorAll("[data-quest-buddy-target]").forEach((el) => el.removeAttribute("data-quest-buddy-target"))
    card.classList.remove("is-welcome", "is-wave", "quest-buddy--large", "quest-buddy--small")
    card.classList.add("is-bye")

    let text = card.querySelector(".quest-buddy__bubble")
    if (!text) {
      text = document.createElement("p")
      text.className = "quest-buddy__bubble"
      card.append(text)
    }
    text.removeAttribute("role")
    text.textContent = "See you soon!"

    overlay.append(card)
    return overlay
  }

  // The same request the link makes through Turbo: DELETE with the CSRF token.
  logOut(href) {
    const form = document.createElement("form")
    form.method = "post"
    form.action = href
    form.hidden = true
    form.dataset.turbo = "false"
    const fields = { _method: "delete" }
    const token = document.querySelector("meta[name=csrf-token]")?.content
    const param = document.querySelector("meta[name=csrf-param]")?.content
    if (token && param) fields[param] = token
    Object.entries(fields).forEach(([name, value]) => {
      const input = document.createElement("input")
      input.type = "hidden"
      input.name = name
      input.value = value
      form.append(input)
    })
    document.body.append(form)
    form.submit()
  }

  storage(action) {
    try {
      if (action === "get") return sessionStorage.getItem(WELCOMED)
      if (action === "set") return sessionStorage.setItem(WELCOMED, this.visitValue)
      return sessionStorage.removeItem(WELCOMED)
    } catch {
      return action === "get" ? this.visitValue : null // storage blocked: just wave, never block logout
    }
  }

  get reducedMotion() {
    return window.matchMedia("(prefers-reduced-motion: reduce)").matches
  }
}
