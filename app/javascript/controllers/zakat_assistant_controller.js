import { Controller } from "@hotwired/stimulus";

// On the Zakat page the assistant sidebar is the zakat assistant; everywhere
// else it is the general one. The sidebar is kept across Turbo visits, so it is
// switched here on arrival and again on leaving. The chat views mark
// themselves with data-chat-kind.
//
// Turbo moves the kept sidebar into the new page only after the page's body is
// swapped in, so the frame is looked up on the next tick, not straight away.
//
// The zakat greeting names the user's zakat method; when the page comes back
// with a different method, the greeting is reloaded to match.
export default class extends Controller {
  static values = { zakatUrl: String, generalUrl: String, method: String };

  connect() {
    this.#scheduleSync();
  }

  methodValueChanged() {
    this.#scheduleSync();
  }

  disconnect() {
    clearTimeout(this.switchTimer);

    setTimeout(() => {
      // A refresh of the Zakat page connects this controller again.
      if (document.querySelector(`[data-controller~="${this.identifier}"]`))
        return;

      const frame = this.#frame();
      if (frame && this.#isZakat(frame))
        this.#load(frame, this.generalUrlValue);
    }, 0);
  }

  #scheduleSync() {
    clearTimeout(this.switchTimer);
    this.switchTimer = setTimeout(() => this.#sync(), 0);
  }

  #sync() {
    const frame = this.#frame();
    if (!frame) return;
    if (!this.#isZakat(frame)) {
      this.#load(frame, this.zakatUrlValue);
      return;
    }

    const greeting = frame.querySelector("[data-zakat-greeting-method]");
    if (greeting && greeting.dataset.zakatGreetingMethod !== this.methodValue)
      frame.reload();
  }

  #frame() {
    return document.getElementById("sidebar_chat");
  }

  // The sidebar frame loads lazily. Until its first load finishes it ignores a
  // new src, then writes the first URL back when that load lands, so on a full
  // page load it would stay on the general assistant. Loading eagerly fetches
  // the new src at once and cancels the first load.
  #load(frame, url) {
    const firstLoadPending =
      frame.loading === "lazy" && !frame.hasAttribute("complete");
    frame.src = url;
    if (firstLoadPending) frame.loading = "eager";
  }

  // Judged by where the frame is going as well as what it shows, so a switch
  // that hasn't finished loading still counts.
  #isZakat(frame) {
    const src = frame.getAttribute("src") || "";
    if (this.#sameUrl(src, this.generalUrlValue)) return false;

    return (
      src.includes("kind=zakat") ||
      Boolean(frame.querySelector("[data-chat-kind='zakat']"))
    );
  }

  #sameUrl(a, b) {
    if (!a || !b) return false;
    return new URL(a, location.href).href === new URL(b, location.href).href;
  }
}
