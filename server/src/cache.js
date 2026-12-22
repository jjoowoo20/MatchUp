// 아주 단순한 메모리 캐시. 무료 API의 분당 호출 제한을 넘지 않기 위해 사용.
const store = new Map();
const loading = new Map(); // 같은 데이터를 동시에 여러 번 부르지 않도록

/** staleSeconds: 만료된 뒤 이 시간 안이면 옛 값을 바로 주고, 새 값은 뒤에서 받아 둔다 */
export async function cached(key, ttlSeconds, loader, { staleSeconds = 0 } = {}) {
  const hit = store.get(key);
  if (hit && hit.expiresAt > Date.now()) return hit.value;
  const usable = hit && hit.expiresAt + staleSeconds * 1000 > Date.now();
  if (loading.has(key)) return usable ? hit.value : loading.get(key);

  const promise = (async () => {
    try {
      const value = await loader();
      store.set(key, { value, expiresAt: Date.now() + ttlSeconds * 1000 });
      return value;
    } catch (e) {
      // 새로 못 받으면(호출 한도 초과 등) 조금 오래된 데이터라도 보여준다
      if (hit) return hit.value;
      throw e;
    } finally {
      loading.delete(key);
    }
  })();
  loading.set(key, promise);
  return usable ? hit.value : promise;
}
