// 외부 API 분당 호출 제한을 넘지 않도록 작업을 일정 간격으로 하나씩 실행하는 큐.
// urgent: 사용자가 기다리는 요청(선수 상세 등)은 쌓여 있는 사진 찾기보다 먼저 실행한다.
export function createRateLimiter(perMinute) {
  const gapMs = Math.ceil(60_000 / perMinute);
  const urgentQueue = [];
  const queue = [];
  let last = 0;
  let running = false;

  async function run() {
    if (running) return;
    running = true;
    while (urgentQueue.length || queue.length) {
      const wait = last + gapMs - Date.now();
      if (wait > 0) await new Promise((r) => setTimeout(r, wait));
      last = Date.now();
      const { task, resolve, reject } = urgentQueue.shift() ?? queue.shift();
      // 실패해도 다음 작업은 계속 진행
      try { resolve(await task()); } catch (e) { reject(e); }
    }
    running = false;
  }

  return function schedule(task, { urgent = false } = {}) {
    return new Promise((resolve, reject) => {
      (urgent ? urgentQueue : queue).push({ task, resolve, reject });
      run();
    });
  };
}
