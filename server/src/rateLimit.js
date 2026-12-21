// 외부 API 분당 호출 제한을 넘지 않도록 작업을 일정 간격으로 하나씩 실행하는 큐.
export function createRateLimiter(perMinute) {
  const gapMs = Math.ceil(60_000 / perMinute);
  let last = 0;
  let chain = Promise.resolve();

  return function schedule(task) {
    const run = chain.then(async () => {
      const wait = last + gapMs - Date.now();
      if (wait > 0) await new Promise((r) => setTimeout(r, wait));
      last = Date.now();
      return task();
    });
    // 실패해도 다음 작업은 계속 진행
    chain = run.catch(() => {});
    return run;
  };
}
