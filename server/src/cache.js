// 아주 단순한 메모리 캐시. 무료 API의 분당 호출 제한을 넘지 않기 위해 사용.
const store = new Map();

export async function cached(key, ttlSeconds, loader) {
  const hit = store.get(key);
  if (hit && hit.expiresAt > Date.now()) return hit.value;

  const value = await loader();
  store.set(key, { value, expiresAt: Date.now() + ttlSeconds * 1000 });
  return value;
}
