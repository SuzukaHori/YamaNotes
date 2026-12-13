import { Controller } from "@hotwired/stimulus";
import { Turbo } from "@hotwired/turbo-rails";
import {
  loadTrialWalk,
  saveTrialWalk,
  clearTrialWalk,
} from "controllers/trial_storage";

// ログインしたとき、お試し中の記録が localStorage に残っていれば、サーバーに保存する
export default class extends Controller {
  static values = { url: String };

  async connect() {
    const walk = loadTrialWalk();
    if (!walk) return;

    // 画面の切り替えで二重に送らないよう、送る前に消しておき、通信に失敗したときだけ戻す
    clearTrialWalk();
    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": document.querySelector("meta[name='csrf-token']")
            ?.content,
        },
        body: JSON.stringify({ walk }),
      });
      const { redirect_url: redirectUrl } = await response.json();
      Turbo.visit(redirectUrl);
    } catch {
      saveTrialWalk(walk);
    }
  }
}
