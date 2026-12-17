import { Controller } from "@hotwired/stimulus";
import {
  loadTrialWalk,
  saveTrialWalk,
  clearTrialWalk,
} from "controllers/trial_storage";

// ログインせずに試せるお試し画面。記録はサーバーに送らず localStorage にだけ保存する
// 駅の進み方や距離の計算は Walk / Station モデルと同じ考え方で行う
export default class extends Controller {
  static targets = [
    "start",
    "stationSelect",
    "walking",
    "currentStation",
    "nextStation",
    "distanceToNext",
    "undoButton",
    "memo",
    "memoSaved",
    "finished",
    "map",
    "record",
    "stationsCount",
    "distance",
    "arrivalList",
    "arrivalTemplate",
  ];

  static values = {
    stations: Array,
    resetConfirm: String,
    stationsCountFormat: String,
    distanceFormat: String,
  };

  connect() {
    this.walk = loadTrialWalk();
    this._render();
  }

  start() {
    const clockwise =
      this.element.querySelector("input[name='trial_clockwise']:checked")
        .value === "true";
    this.walk = {
      clockwise,
      arrivals: [this._newArrival(Number(this.stationSelectTarget.value))],
    };
    this._saveAndRender();
  }

  arrive() {
    if (this._isFinished()) return;

    const next = this._nextStation(this._currentStation());
    this.walk.arrivals.push(this._newArrival(next.id));
    this._saveAndRender();
  }

  // 到着の記録と同じく、最後の到着だけ取り消せる
  undo() {
    if (this.walk.arrivals.length <= 1) return;

    this.walk.arrivals.pop();
    this._saveAndRender();
  }

  saveMemo() {
    this.walk.arrivals.at(-1).memo = this.memoTarget.value;
    saveTrialWalk(this.walk);
    this._renderArrivalList();
    this.memoSavedTarget.classList.remove("hidden");
  }

  reset() {
    if (!confirm(this.resetConfirmValue)) return;

    clearTrialWalk();
    this.walk = null;
    this._render();
  }

  _newArrival(stationId) {
    return {
      station_id: stationId,
      arrived_at: new Date().toISOString(),
      memo: "",
    };
  }

  _saveAndRender() {
    saveTrialWalk(this.walk);
    this._render();
  }

  _render() {
    const started = Boolean(this.walk);
    this.startTarget.classList.toggle("hidden", started);
    this.recordTarget.classList.toggle("hidden", !started);
    if (!started) {
      this.walkingTarget.classList.add("hidden");
      this.finishedTarget.classList.add("hidden");
      this.mapTarget.replaceChildren();
      return;
    }

    const finished = this._isFinished();
    this.walkingTarget.classList.toggle("hidden", finished);
    this.finishedTarget.classList.toggle("hidden", !finished);
    if (!finished) this._renderWalking();
    this._renderRecord();
    this._renderArrivalList();
    this._renderMap();
  }

  _renderWalking() {
    const current = this._currentStation();
    this.currentStationTarget.textContent = current.name_i18n;
    this.nextStationTarget.textContent = this._nextStation(current).name_i18n;
    this.distanceToNextTarget.textContent = this._distanceToNext(current);
    this.undoButtonTarget.classList.toggle(
      "hidden",
      this.walk.arrivals.length <= 1,
    );
    this.memoTarget.value = this.walk.arrivals.at(-1).memo;
    this.memoSavedTarget.classList.add("hidden");
  }

  _renderRecord() {
    const walked = this.walk.arrivals.length - 1;
    this.stationsCountTarget.textContent = this._format(
      this.stationsCountFormatValue,
      { walked, remaining: Math.max(this.stationsValue.length - walked, 0) },
    );

    const total = this._round(
      this.stationsValue.reduce(
        (sum, s) => sum + s.clockwise_distance_to_next,
        0,
      ),
    );
    const arrived = this._arrivedDistance(total);
    this.distanceTarget.textContent = this._format(this.distanceFormatValue, {
      arrived,
      remaining: this._round(total - arrived),
    });
  }

  _renderArrivalList() {
    const items = this.walk.arrivals.map((arrival) => {
      const item = this.arrivalTemplateTarget.content.cloneNode(true);
      item.querySelector("[data-field='station']").textContent = this._station(
        arrival.station_id,
      ).name_i18n;
      item.querySelector("[data-field='arrivedAt']").textContent = new Date(
        arrival.arrived_at,
      ).toLocaleString(document.documentElement.lang, {
        month: "numeric",
        day: "numeric",
        hour: "2-digit",
        minute: "2-digit",
      });
      item.querySelector("[data-field='memo']").textContent = arrival.memo;
      return item;
    });
    this.arrivalListTarget.replaceChildren(...items);
  }

  // map_controller.js は接続時に一度だけ地図を描くため、到着のたびに要素ごと作り直す
  _renderMap() {
    const wrapper = document.createElement("div");
    wrapper.dataset.controller = "map";
    wrapper.dataset.mapStationsValue = JSON.stringify(this.stationsValue);
    wrapper.dataset.mapArrivedIdsValue = JSON.stringify(
      this.walk.arrivals.map((arrival) => arrival.station_id),
    );
    wrapper.dataset.mapCurrentIdValue = String(this._currentStation().id);

    const map = document.createElement("div");
    map.id = "map";
    map.className = "w-full h-[440px] md:h-[500px]";
    wrapper.appendChild(map);
    this.mapTarget.replaceChildren(wrapper);
  }

  _station(id) {
    return this.stationsValue.find((station) => station.id === id);
  }

  _currentStation() {
    return this._station(this.walk.arrivals.at(-1).station_id);
  }

  _nextStation(station) {
    if (this.walk.clockwise) {
      return this._station(station.clockwise_next_station_id);
    }
    return this.stationsValue.find(
      (s) => s.clockwise_next_station_id === station.id,
    );
  }

  _distanceToNext(station) {
    return this.walk.clockwise
      ? station.clockwise_distance_to_next
      : this._nextStation(station).clockwise_distance_to_next;
  }

  _arrivedDistance(total) {
    if (this._isFinished()) return total;

    const arrivals = this.walk.arrivals.slice(0, -1);
    return this._round(
      arrivals.reduce(
        (sum, arrival) =>
          sum + this._distanceToNext(this._station(arrival.station_id)),
        0,
      ),
    );
  }

  // 出発駅に戻ってきたら一周完了(Walk#finished? と同じ)
  _isFinished() {
    return this.walk.arrivals.length > this.stationsValue.length;
  }

  _round(number) {
    return Math.round(number * 100) / 100;
  }

  _format(template, values) {
    return template.replace(/%\{(\w+)\}/g, (_, key) => values[key]);
  }
}
