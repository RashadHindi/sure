import { Controller } from "@hotwired/stimulus";

// On the Zakat page the assistant sidebar is the zakat assistant. The sidebar
// is kept across Turbo visits, so it is switched here: on arrival, unless it
// already shows a zakat chat, and back to the general assistant on leaving if
// no zakat question was asked. The chat views mark themselves with
// data-chat-kind (and data-chat-new before the first message).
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
      if (frame && this.#isEmptyZakat(frame)) frame.src = this.generalUrlValue;
    }, 0);
  }

  #frame() {
    return document.getElementById("sidebar_chat");
  }

  #isZakat(frame) {
    return (
      Boolean(frame.querySelector("[data-chat-kind='zakat']")) ||
      this.#loadsZakatStart(frame)
    );
  }

  #isEmptyZakat(frame) {
    if (frame.querySelector("[data-chat-kind='zakat']:not([data-chat-new])"))
      return false;

    return (
      Boolean(frame.querySelector("[data-chat-kind='zakat'][data-chat-new]")) ||
      this.#loadsZakatStart(frame)
    );
  }

  #loadsZakatStart(frame) {
    return (frame.getAttribute("src") || "").includes("kind=zakat");
  }
}
