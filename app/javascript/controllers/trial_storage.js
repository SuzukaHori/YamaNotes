// お試し中の記録を localStorage に保存する
// 形式: { clockwise: boolean, arrivals: [{ station_id, arrived_at, memo }] }
const STORAGE_KEY = "yamanotes_trial_walk";

export function loadTrialWalk() {
  try {
    return JSON.parse(localStorage.getItem(STORAGE_KEY));
  } catch {
    return null;
  }
}

export function saveTrialWalk(walk) {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(walk));
}

export function clearTrialWalk() {
  localStorage.removeItem(STORAGE_KEY);
}
