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
      const { task, resolve, reject } = urgentQueue.shift() ?? queue.pop(); // 사진은 방금 연 화면 것부터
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

/** 최근 1분 동안 perMinute 번까지는 바로 실행하고, 넘으면 자리가 날 때까지 기다린다. */
export function createWindowLimiter(perMinute, windowMs = 60_000) {
  const starts = [];
  let chain = Promise.resolve();
  return function acquire() {
    chain = chain.then(async () => {
      while (starts.length && Date.now() - starts[0] >= windowMs) starts.shift();
      if (starts.length >= perMinute) {
        await new Promise((r) => setTimeout(r, starts[0] + windowMs - Date.now()));
        starts.shift();
      }
      starts.push(Date.now());
    });
    return chain;
  };
}

/** within 과 같지만, 늦어서 빠진 것이 있었는지 late 에 남긴다 */
export function lateTracker() {
  const t = {
    late: false,
    async within(promise, ms) {
      let done = false;
      const result = await within(promise.finally(() => { done = true; }), ms);
      if (!done) t.late = true;
      return result;
    },
  };
  return t;
}

/** ms 안에 안 끝나면 null. 일은 뒤에서 계속되고 캐시에 남아서, 다음에 열면 나온다 */
export function within(promise, ms) {
  let timer;
  return Promise.race([
    promise.catch((e) => { console.warn('[늦거나 실패]', e.message); return null; }),
    new Promise((r) => { timer = setTimeout(() => r(null), ms); }),
  ]).finally(() => clearTimeout(timer));
}
