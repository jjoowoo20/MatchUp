// 영어 위키백과 선수 문서의 정보 상자({{Infobox football biography}})에서 경력을 읽는다.
// 위키데이터보다 최신이고 유스팀, 임대, 경기 수까지 있다.

/** {{ }} 짝을 맞춰 정보 상자 안쪽만 */
function boxOf(text) {
  const start = text.search(/\{\{\s*Infobox football biography/i);
  if (start < 0) return null;
  let depth = 0;
  for (let i = start; i < text.length - 1; i++) {
    const two = text.slice(i, i + 2);
    if (two === '{{') { depth++; i++; } else if (two === '}}') {
      depth--; i++;
      if (depth === 0) return text.slice(start + 2, i - 1);
    }
  }
  return null;
}

function fieldsOf(text) {
  const box = boxOf(text.replace(/<!--[\s\S]*?-->/g, '').replace(/<ref[^>]*\/>/g, '').replace(/<ref[\s\S]*?<\/ref>/g, '').replace(/<br\s*\/?>/gi, ' '));
  if (!box) return null;
  let s = box.replace(/\[\[([^\]|]*)\|([^\]]*)\]\]/g, '[[$1¦$2]]'); // 링크 안의 | 는 칸 구분이 아니다
  for (let before; before !== s;) {
    before = s;
    s = s.replace(/\{\{([^{}]*)\}\}/g, (_, inner) => (/^\s*(nowrap|small|nobr)\s*\|/i.test(inner) ? inner.slice(inner.indexOf('|') + 1) : ' '));
  }
  const out = {};
  for (const part of s.split('|').slice(1)) {
    const at = part.indexOf('=');
    // youthyears1, youth_years1 둘 다 쓰인다
    if (at > 0) out[part.slice(0, at).trim().toLowerCase().replaceAll('_', '')] = part.slice(at + 1).trim();
  }
  return out;
}

/** "67" 또는 링크로 적힌 "[[…|67]]" */
const count = (v) => {
  const n = (v ?? '').replace(/^\[\[(?:[^\]¦]*¦)?/, '').replace(/^'+/, '').trim();
  return /^\d+/.test(n) ? Number.parseInt(n, 10) : undefined;
};

function spell(years, club, caps, goals) {
  const link = club.match(/\[\[([^\]¦]+)(?:¦([^\]]+))?\]\]/);
  const plain = club.replace(/\[\[(?:[^\]¦]*¦)?([^\]]*)\]\]/g, '$1').replace(/<[^>]+>|'{2,}|→|\(.*?\)/g, ' ').replace(/\s+/g, ' ').trim();
  const name = (link?.[2] ?? link?.[1] ?? plain).replace(/'{2,}/g, '').trim();
  if (!name) return null;
  const [from, to] = (years ?? '').match(/\d{4}/g) ?? [];
  const open = /\d{4}\s*(?:[–—-]|&ndash;)\s*$/.test((years ?? '').trim()); // "2024–" = 지금까지
  return {
    name,
    page: link ? link[1].split('#')[0].replaceAll('_', ' ').trim() || undefined : undefined,
    from,
    to: to ?? (open ? undefined : from),
    apps: count(caps),
    goals: count(goals),
    loan: /→|\bloan\b/i.test(club) || undefined,
  };
}

/** [{name, page, from, to, apps, goals, loan, youth, national}] 정보 상자가 없으면 null */
export function readInfobox(text) {
  const f = fieldsOf(text);
  if (!f) return null;
  const list = (years, clubs, caps, goals, extra) => {
    const out = [];
    for (let i = 1; i <= 30; i++) {
      const s = f[clubs + i] && spell(f[years + i], f[clubs + i], f[caps + i], f[goals + i]);
      if (s) out.push({ ...s, ...extra });
    }
    return out;
  };
  return [
    ...list('youthyears', 'youthclubs', '', '', { youth: true }),
    ...list('years', 'clubs', 'caps', 'goals'),
    ...list('nationalyears', 'nationalteam', 'nationalcaps', 'nationalgoals', { national: true }),
  ];
}
