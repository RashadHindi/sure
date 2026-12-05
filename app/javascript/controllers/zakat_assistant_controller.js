import { Controller } from "@hotwired/stimulus";

// On the Zakat page the assistant sidebar is the zakat assistant; everywhere
// else it is the general one. The sidebar is kept across Turbo visits, so it is
// switched here on arrival and again on leaving. The chat views mark
// themselves with data-chat-kind.
//
// Turbo moves the kept sidebar into the new page only after the page's body is
// swapped in, so the frame is looked up on the next tick, not straight away.
export default class extends Controller {
  static values = { zakatUrl: String, generalUrl: String };

  connect() {
    this.switchTimer = setTimeout(() => {
      const frame = this.#frame();
      if (frame && !this.#isZakat(frame)) frame.src = this.zakatUrlValue;
    }, 0);
  }

  disconnect() {
    clearTimeout(this.switchTimer);

    setTimeout(() => {
      // A refresh of the Zakat page connects this controller again.
      if (document.querySelector(`[data-controller~="${this.identifier}"]`))
        return;

      const frame = this.#frame();
      if (frame && this.#isZakat(frame)) frame.src = this.generalUrlValue;
    }, 0);
  }

  #frame() {
    return document.getElementById("sidebar_chat");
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
