const cats = ['Жильё и ЖКХ', 'Продукты', 'Кафе и рестораны', 'Транспорт', 'Покупки', 'Здоровье', 'Досуг', 'Прочее']
const colors = ['#13765f', '#91ce99', '#f7b466', '#81acd5', '#b19cde', '#e68d83', '#e2cd65', '#98aca8']
const modes = ['Комфортный', 'Сбалансированный', 'Экономный', 'Макс. накопления', 'Целевой', 'Индивидуальный']
const cut = [0, 10, 20, 35, 0, 15]

function money(s) {
  const v = String(s).replace(/[\s₽]/g, '').replace(',', '.').replace('−', '-')
  if (!/^[+-]?\d{1,10}(\.\d{1,2})?$/.test(v)) throw Error('Проверьте сумму в рублях')
  return Math.round(Number(v) * 100)
}

function date(s) {
  let d = s.trim().split(/[ T]/)[0].replace(/^(\d\d)\.(\d\d)\.(\d{4})$/, '$3-$2-$1')
  if (!/^\d{4}-\d\d-\d\d$/.test(d) || isNaN(Date.parse(d)) || new Date(d).toISOString().slice(0, 10) !== d) throw Error('Проверьте дату')
  return d
}

function category(t) {
  let i = [/аренд|жкх|квартплат/i, /пят[её]роч|pyater|магнит|продукт|перекр[её]ст|вкусвилл/i, /кафе|кофе|ресторан|cofix|пицц/i, /такси|метро|яндекс го|yandex go|азс/i, /ozon|wildberries|озон|одежд/i, /аптек|клиник|врач/i, /кино|театр|концерт/i].findIndex(x => x.test(t))
  return i < 0 ? 7 : i
}

function plan(db, mode) {
  const months = [...new Set(db.ops.map(x => x.d.slice(0, 7)))].sort().slice(-3)
  const ops = db.ops.filter(x => months.includes(x.d.slice(0, 7)))
  const avg = f => Math.round(ops.reduce((s, x) => s + f(x), 0) / (months.length || 1))
  const income = db.income ?? avg(x => Math.max(0, x.a))
  const base = cats.map((_, i) => avg(x => x.c === i ? Math.max(0, -x.a) : 0))
  const total = a => a.reduce((s, x) => s + x, 0)
  const forecast = base.map((v, i) => Math.round(v * (1 + db.rates[i] / 100)))
  const flexible = total(forecast.filter((_, i) => !db.lock.includes(i)))
  let rate = mode === 4 ? (flexible ? Math.min(.35, Math.max(0, (db.goal + total(forecast) - income) / flexible)) : 0) : mode === 5 ? db.custom / 100 : cut[mode] / 100
  const limits = forecast.map((v, i) => db.lock.includes(i) ? v : Math.round(v * (1 - rate)))
  return {
    months,
    income,
    base,
    forecast,
    limits,
    spent: total(base),
    cost: total(limits),
    left: income - total(limits),
    rate
  }
}

function csv(text) {
  const sep = [';', ',', '\t'].sort((a, b) => text.split('\n')[0].split(b).length - text.split('\n')[0].split(a).length)[0]
  let rows = [],
    line = [],
    v = '',
    q = false
  for (let i = 0; i < text.length; i++) {
    const c = text[i]
    if (c === '"') {
      if (q && text[i + 1] === '"') {
        v += '"';
        i++
      } else q = !q
    } else if (!q && c === sep) {
      line.push(v);
      v = ''
    } else if (!q && c === '\n') {
      line.push(v.trim());
      if (line.some(Boolean)) rows.push(line);
      line = [];
      v = ''
    } else v += c
  }
  if (q) throw Error('Незакрытые кавычки')
  if (v || line.length) rows.push([...line, v.trim()])
  if (rows.length < 2 || rows[0].length < 3) throw Error('Нужны заголовки и хотя бы одна операция')
  return rows
}

function unique(old, items) {
  const key = x => JSON.stringify([x.d, x.a, x.t.toLowerCase()])
  const counts = new Map()
  for (const x of old) counts.set(key(x), (counts.get(key(x)) || 0) + 1)
  return items.filter(x => {
    let k = key(x),
      n = counts.get(k) || 0;
    counts.set(k, n - 1);
    return n < 1
  })
}
