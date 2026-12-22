const $ = s => document.querySelector(s),
  dlg = $('dialog'),
  app = $('#app')
const esc = t => String(t).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;')
const rub = n => (n / 100).toLocaleString('ru-RU') + ' ₽'
const month = d => new Date(d + '-01').toLocaleString('ru', {
  month: 'long',
  year: 'numeric'
}).replace(' г.', '')
const today = () => new Date().toLocaleDateString('sv-SE')

function fresh(demo = false) {
  const db = {
    demo,
    ops: [],
    mode: 1,
    lock: [0, 5],
    custom: 15,
    goal: demo ? 3500000 : 2000000,
    rates: cats.map(() => 0),
    income: null
  }
  if (demo)
    for (let k = 0; k < 3; k++) {
      const dt = new Date(2026, 10 - k, 12)
      const m = dt.toLocaleDateString('sv-SE').slice(0, 7);
      [32000, 18600 + 700 * (k - 1), 11200, 6800, 9400, 3500, 5200, 2300, -115000].forEach((a, i) => db.ops.push({
        d: m + '-' + (i === 8 ? '01' : 10 + i),
        a: -100 * a,
        c: i % 8,
        t: ['Аренда и ЖКХ', 'Продукты за месяц', 'Кафе и рестораны', 'Метро и такси', 'Одежда', 'Аптека', 'Кино и театр', 'Прочее', 'Зарплата'][i]
      }))
    }
  return db
}
let db = JSON.parse(localStorage.getItem('lad1') || 'null') || fresh(true),
  page = 0

function save() {
  try {
    localStorage.setItem('lad1', JSON.stringify(db))
  } catch {
    alert('Не удалось сохранить изменения. Проверьте свободное место в браузере.')
  }
  dlg.close();
  render()
}

function go(i) {
  page = i;
  render();
  scrollTo(0, 0)
}

function modal(title, html, btn, fn) {
  $('#heading').textContent = title;
  $('#fields').innerHTML = html;
  $('#submit').textContent = btn;
  $('#err').textContent = ''
  $('form').onsubmit = e => {
    e.preventDefault();
    try {
      fn(new FormData(e.target))
    } catch (err) {
      $('#err').textContent = err.message
    }
  }
  if (!dlg.open) dlg.showModal()
}
const field = (label, n, v = '', extra = '') => `<label>${label}<input name="${n}" value="${esc(v)}" ${extra}></label>`
const select = (label, n, opts, val) => `<label>${label}<select name="${n}">${opts.map((t,i)=>`<option value="${i}" ${i===val?'selected':''}>${esc(t)}</option>`).join('')}</select></label>`
const actions = '<div class="actions"><button onclick="upload()">↑　Импорт CSV</button><button class="primary" onclick="edit()">＋ Операция</button></div>'

function render() {
  const p = plan(db, db.mode),
    tabs = ['Обзор', 'Операции', 'Планирование']
  $('nav').innerHTML = tabs.map((x, i) => `<button onclick="go(${i})" class="${page===i?'active':''}">${x}</button>`).join('')
  $('#profile').textContent = db.demo ? 'Демоданные ⌄' : 'Мои данные ⌄';
  $('#profile').onclick = settings
  const period = p.months.length ? [...new Set([month(p.months[0]), month(p.months.at(-1))])].join(' — ') : 'Добавьте доходы и расходы'
  app.innerHTML = `<div class="row title"><div><h1>${['Обзор финансов','Операции','План на месяц'][page]}</h1><p>${page===1?db.ops.length+' операций • один счёт в рублях':'Основа расчёта · '+period}</p></div>${page===2?'<button onclick="params()">Параметры расчёта</button>':actions}</div>` + (page === 0 ? overview(p) : page === 1 ? operations() : planning(p))
}

function bars(p, planned = false) {
  const data = planned ? p.limits : p.base,
    total = planned ? p.cost : p.spent
  return data.map((v, i) => ({
    i,
    v
  })).filter(x => x.v || p.base[x.i]).sort((a, b) => b.v - a.v).map(({
    i,
    v
  }) => `<div class="line"><span class="dot" style="background:${colors[i]}"></span><div class="grow">${cats[i]}${planned&&db.lock.includes(i)?' <small>• фикс.</small>':''}<div class="track"><div style="background:${colors[i]};width:${100*v/Math.max(1,...data)}%"></div></div></div><div class="amount">${rub(v)}<br><small>${planned?'было '+rub(p.base[i]):Math.round(v*100/total)+'%'}</small></div></div>`).join('') || '<p class="note">Здесь появятся расходы по категориям.</p>'
}

function overview(p) {
  const diff = p.spent - p.cost
  return `<section class="stats"><article class="hero"><div>${p.left<0?'Дефицит по плану':'Можно отложить'}<div class="big">${rub(Math.abs(p.left))}</div><small>${modes[db.mode]} режим</small></div><button onclick="go(2)">Изменить план　→</button></article>
 ${['Доход','Расходы'].map((t,i)=>`<article><div class="row"><span class="icon ${i?'orange':''}">${i?'↗':'↙'}</span>${t}</div><div class="big">${rub(i?p.spent:p.income)}</div><small>${!i&&db.income!==null?'Задан вручную':'В среднем за месяц'}</small></article>`).join('')}</section>
 <div class="grid"><article><div class="row"><h2>Структура расходов</h2><span class="tag">За месяц</span></div><div class="stack">${p.base.map((v,i)=>v?`<div style="flex:${v};background:${colors[i]}"></div>`:'').join('')}</div>${bars(p)}</article>
 <div><article><div class="row"><h2>План на месяц</h2><button class="link" onclick="go(2)">Все режимы →</button></div>
 ${[['Доход',p.income],['Лимит расходов',p.cost],['Остаток',p.left]].map(([t,v])=>`<div class="line">${t}<b>${rub(v)}</b></div>`).join('')}
 <p class="note">${p.left<0?'Расходы превышают доход. Пересмотрите лимиты в плане.':diff>0?'По плану расходы снизятся на '+rub(diff)+' по сравнению со средним месяцем.':diff<0?'С учётом настроек расходы вырастут на '+rub(-diff)+'.':'План сохраняет привычный уровень расходов.'}</p></article>
 <article><div class="row"><h2>Цель накоплений</h2><button class="link" onclick="params()">Изменить</button></div><div class="line">В месяц<b>${rub(db.goal)}</b></div><div class="track"><div style="background:#218866;width:${Math.max(0,Math.min(100,p.left*100/db.goal))}%"></div></div><p style="margin-top:12px">${p.left>=db.goal?'План покрывает цель.':'До цели по плану не хватает '+rub(db.goal-p.left)+'.'}</p></article></div></div>`
}

function planning(p) {
  return `<p>Выберите режим, чтобы пересчитать лимиты. В карточках указан остаток на конец месяца.</p><div class="modes">${modes.map((t,i)=>{let a=plan(db,i);return `<button class="mode ${db.mode===i?'chosen':''}" onclick="db.mode=${i};save()">${t}<b class="${a.left<0?'negative':'positive'}">${rub(a.left)}</b><small>Сокращение ${+(100*a.rate).toFixed(2)}%</small></button>`}).join('')}</div>
 <div class="grid"><article><h2>Лимиты по категориям</h2>${bars(p,true)}</article><div><article><h2>${modes[db.mode]} режим</h2><div class="line">Доход <b>${rub(p.income)}</b></div><div class="line">Расходы <b>${rub(p.cost)}</b></div><div class="line">Остаток <b>${rub(p.left)}</b></div>
 <p class="note">${p.left<0?'Дефицит '+rub(-p.left)+'. ':''}${p.left<db.goal?'До цели не хватает '+rub(db.goal-p.left)+'.':'Цель '+rub(db.goal)+' достижима.'} ${db.mode===4?'Целевой режим сокращает гибкие расходы до 35%, чтобы приблизиться к цели.':''}</p>
 <button class="primary full" onclick="params()">Настроить расчёт</button></article><article><h2>Как считаем</h2><p style="margin-top:12px">Берём среднее за последние три месяца с операциями или за доступные месяцы. Неполные месяцы считаем целиком. Учитываем заданный вручную рост цен, затем сокращаем расходы по выбранному режиму. Фиксированные категории сохраняем с поправкой на цены.</p></article></div></div>`
}

function params() {
  modal('Параметры расчёта', field('Доход, ₽ · пусто для среднего', 'income', db.income === null ? '' : db.income / 100) + field('Цель накоплений в месяц, ₽', 'goal', db.goal / 100, 'required') + field('Сокращение в индивидуальном режиме, %', 'custom', db.custom, 'type="number" min="0" max="100" required') + '<p class="note">Отметьте категории, которые нельзя сокращать. Справа задайте ожидаемое изменение цен на следующий месяц в процентах. Данные не загружаются автоматически.</p>' + cats.map((t, i) => `<div class="line"><span><input id="l${i}" type="checkbox" name="lock" value="${i}" ${db.lock.includes(i)?'checked':''}> <label style="display:inline" for="l${i}">${t}</label></span><input aria-label="Изменение цен ${t}" style="width:82px" type="number" min="-100" max="500" step=".01" name="rate" value="${db.rates[i]}" required></div>`).join(''), 'Сохранить', f => {
    let income = f.get('income').trim() ? money(f.get('income')) : null,
      goal = money(f.get('goal'))
    if (income < 0 || goal <= 0) throw Error('Проверьте доход и цель')
    Object.assign(db, {
      income,
      goal,
      custom: +f.get('custom'),
      lock: f.getAll('lock').map(Number),
      rates: f.getAll('rate').map(Number)
    });
    save()
  })
}

function settings() {
  modal('Настройки данных', '<p class="note">Сейчас открыты ' + (db.demo ? 'демоданные' : 'ваши данные') + '. Все операции и настройки этого профиля хранятся локально. При сбросе они будут удалены.</p><button class="full" type="button" onclick="resetDB(false)">Начать с чистого листа</button><button class="full" type="button" onclick="resetDB(true)">Загрузить демопример</button>', 'Закрыть', () => dlg.close())
}

function resetDB(demo) {
  if (confirm('Заменить текущие данные и настройки? Отменить замену нельзя.')) {
    db = fresh(demo);
    page = 0;
    save()
  }
}

function operations() {
  return '<article><input type="search" placeholder="Поиск по описанию" oninput="filterRows(this.value)"><div id="rows">' + rows('') + '</div></article>'
}

function filterRows(q) {
  $('#rows').innerHTML = rows(q)
}

function rows(q) {
  return db.ops.map((x, i) => ({
    ...x,
    i
  })).filter(x => x.t.toLowerCase().includes(q.toLowerCase())).sort((a, b) => b.d.localeCompare(a.d)).map(x => `<div class="line"><span class="dot" style="background:${x.a<0?colors[x.c]:'#13765f'}"></span><div class="grow">${esc(x.t)}<br><small>${x.d.split('-').reverse().join('.')} · ${x.a<0?cats[x.c]:'Доход'}</small></div><b class="${x.a>0?'positive':''}">${rub(x.a)}</b><button class="link" aria-label="Изменить" onclick="edit(${x.i})">✎</button></div>`).join('') || '<p class="note">Операций нет</p>'
}

function edit(i) {
  const x = db.ops[i] || {
    d: today(),
    a: 0,
    t: '',
    c: -1
  }
  modal(i == null ? 'Новая операция' : 'Изменить операцию', select('Тип', 'type', ['Расход', 'Доход'], +(x.a > 0)) + field('Сумма, ₽', 'a', Math.abs(x.a) / 100 || '', 'required') + field('Дата', 'd', x.d, 'type="date" required') + field('Описание', 't', x.t, 'required maxlength="200"') + select('Категория расхода', 'c', ['Определить автоматически', ...cats], x.c + 1) + (i == null && db.demo ? '<p class="note">Первая операция заменит демопример.</p>' : '') + (i != null ? '<button type="button" class="link full negative" onclick="removeOp(' + i + ')">Удалить операцию</button>' : ''), 'Сохранить', f => {
    const t = f.get('t').trim(),
      a = money(f.get('a')),
      d = date(f.get('d'))
    if (!t || a <= 0) throw Error('Введите описание и положительную сумму')
    let op = {
      t,
      a: +f.get('type') ? a : -a,
      d,
      c: +f.get('c') ? +f.get('c') - 1 : category(t)
    }
    if (i == null) {
      if (db.demo) db = fresh();
      db.ops.push(op)
    } else db.ops[i] = op
    page = 1;
    save()
  })
}

function removeOp(i) {
  if (confirm('Удалить операцию?')) {
    db.ops.splice(i, 1);
    save()
  }
}

function upload() {
  modal('Импорт операций', '<p class="note">CSV с заголовками в первой строке. Нужны дата, сумма со знаком и описание. Расходы должны быть отрицательными. Исключите переводы между своими счетами. Используйте обезличенные данные.</p><a class="link" href="example.csv" download>Скачать пример CSV</a>' + field('Выберите файл до 1 МБ', 'file', '', 'type="file" accept=".csv" required'), 'Выбрать столбцы', f => {
    const file = f.get('file')
    if (file.size > 1000000) throw Error('Файл больше 1 МБ')
    file.arrayBuffer().then(buf => {
      let raw = new TextDecoder().decode(buf)
      if (raw.includes('�')) raw = new TextDecoder('windows-1251').decode(buf)
      const [h, ...data] = csv(raw)
      if (data.length > 5000) throw Error('Лимит 5000 строк')
      modal('Столбцы выписки', ['Дата', 'Сумма', 'Описание'].map((s, i) => select(s, 'f' + i, h, h.findIndex(t => [/дат/i, /сумм/i, /опис|назнач|детал/i][i].test(t)))).join(''), 'Проверить', f => {
        let cols = [0, 1, 2].map(i => +f.get('f' + i))
        if (new Set(cols).size < 3) throw Error('Выберите три разных столбца')
        let items = data.map((r, i) => {
          try {
            let [dt, amt, txt] = cols.map(j => r[j]?.trim() || ''), d = date(dt), a = money(amt)
            if (!a || !txt || txt.length > 200) throw Error('Проверьте сумму и описание (до 200 символов)')
            return {
              d,
              a,
              t: txt,
              c: category(txt)
            }
          } catch (e) {
            throw Error('Строка ' + (i + 2) + '. ' + e.message)
          }
        })
        let add = unique(db.demo ? [] : db.ops, items)
        if (!add.length) throw Error('Все операции уже добавлены')
        const sum = sign => rub(add.reduce((s, x) => s + Math.max(0, sign * x.a), 0))
        modal('Проверка импорта', `<p class="note">Новых операций — ${add.length}. Пропущено совпадений по дате, сумме и описанию — ${items.length-add.length}.<br>Доходы — ${sum(1)}<br>Расходы — ${sum(-1)}<br>${db.demo?'Импорт заменит демопример.':''}</p>` + add.slice(0, 5).map(x => `<div class="line"><div class="grow">${esc(x.t)}<br><small>${x.d}</small></div>${rub(x.a)}</div>`).join(''), 'Импортировать', () => {
          if (db.demo) db = fresh();
          db.ops.push(...add);
          page = 1;
          save()
        })
      })
    }).catch(e => $('#err').textContent = e.message)
  })
}
render()
