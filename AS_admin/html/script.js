(() => {
  const root = document.getElementById('root');
  const toast = document.getElementById('toast');

  let me = null;
  let players = [];
  let vehiclesData = { categories: [], vehicles: [] };

  const QUICK_WEAPONS = [
    { name: 'Pistol',       model: 'WEAPON_PISTOL'       },
    { name: 'Combat Pistol',model: 'WEAPON_COMBATPISTOL' },
    { name: 'SMG',          model: 'WEAPON_SMG'          },
    { name: 'AK (Assault)', model: 'WEAPON_ASSAULTRIFLE' },
    { name: 'Carbine',      model: 'WEAPON_CARBINERIFLE' },
    { name: 'Shotgun',      model: 'WEAPON_PUMPSHOTGUN'  },
    { name: 'Sniper',       model: 'WEAPON_SNIPERRIFLE'  },
    { name: 'Bate',         model: 'WEAPON_BAT'          },
    { name: 'Cuchillo',     model: 'WEAPON_KNIFE'        },
  ];

  const WEATHERS = ['EXTRASUNNY', 'CLEAR', 'CLOUDS', 'OVERCAST', 'RAIN', 'THUNDER', 'FOGGY', 'SMOG', 'XMAS', 'HALLOWEEN', 'SNOW', 'BLIZZARD'];

  // ---------- Utils ----------
  const $  = (sel) => document.querySelector(sel);
  const $$ = (sel) => [...document.querySelectorAll(sel)];

  function showToast(msg) {
    toast.textContent = msg;
    toast.classList.remove('hidden');
    clearTimeout(showToast._t);
    showToast._t = setTimeout(() => toast.classList.add('hidden'), 2200);
  }

  function api(name, ...args) {
    return fetch(`https://${GetParentResourceName()}/call`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name, args })
    }).then(r => r.json()).catch(() => ({ ok: false }));
  }

  function closeUI() {
    fetch(`https://${GetParentResourceName()}/close`, {
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}'
    });
  }

  // ---------- Tabs ----------
  function switchTab(name) {
    $$('.tab').forEach(t => t.classList.toggle('active', t.dataset.tab === name));
    $$('.tab-panel').forEach(p => p.classList.toggle('active', p.dataset.panel === name));
    if (name === 'logs')     refreshLogs();
    if (name === 'players')  refreshPlayers();
    if (name === 'vehicles') renderVehicles();
    if (['money', 'items', 'inventory', 'weapons', 'announce'].includes(name)) refreshPlayerSelects();
  }

  $$('.tab').forEach(t => t.addEventListener('click', () => switchTab(t.dataset.tab)));

  // ---------- Close ----------
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') closeUI(); });
  $('[data-close]').addEventListener('click', closeUI);

  // ---------- Players ----------
  function refreshPlayers() {
    api('getPlayers').then(resp => {
      players = (resp && resp.result && resp.result[0]) || [];
      renderPlayers();
      refreshPlayerSelects();
    });
  }

  function renderPlayers() {
    const search = ($('#players-search').value || '').toLowerCase();
    const body = $('#players-body');
    body.innerHTML = '';
    players
      .filter(p => !search
        || String(p.id).includes(search)
        || (p.name || '').toLowerCase().includes(search)
        || ((p.firstname || '') + ' ' + (p.lastname || '')).toLowerCase().includes(search)
        || (p.identifier || '').toLowerCase().includes(search))
      .forEach(p => {
        const tr = document.createElement('tr');
        const charName = (p.firstname || p.lastname)
          ? `${p.firstname || ''} ${p.lastname || ''}`.trim() : '—';
        tr.innerHTML = `
          <td><b>${p.id}</b></td>
          <td>${escapeHtml(p.name)}</td>
          <td>${escapeHtml(charName)}</td>
          <td title="${escapeHtml(p.identifier || '')}"><code>${escapeHtml((p.identifier || '').slice(0, 24))}…</code></td>
          <td>${escapeHtml(p.group || 'user')}</td>
          <td>${p.ping || 0}</td>
          <td class="mini-actions">
            <button class="btn" data-pa="tp">TP a él</button>
            <button class="btn" data-pa="bring">Traer</button>
            <button class="btn" data-pa="revive">Revivir</button>
            <button class="btn" data-pa="heal">Curar</button>
            <button class="btn" data-pa="freeze">Freeze</button>
            <button class="btn" data-pa="unfreeze">Unfreeze</button>
            <button class="btn" data-pa="spectate">Spectate</button>
            <button class="btn" data-pa="inv">Inventario</button>
            <button class="btn danger" data-pa="kick">Kick</button>
          </td>`;
        tr.querySelectorAll('[data-pa]').forEach(btn => {
          btn.addEventListener('click', () => handlePlayerAction(p, btn.dataset.pa));
        });
        body.appendChild(tr);
      });
  }

  function handlePlayerAction(p, act) {
    switch (act) {
      case 'tp':       return api('teleportToPlayer', p.id).then(() => showToast(`TP a ${p.name}`));
      case 'bring':    return api('bringPlayer',      p.id).then(() => showToast(`Traído ${p.name}`));
      case 'revive':   return api('revive',           p.id).then(() => showToast(`Revivido ${p.name}`));
      case 'heal':     return api('heal',             p.id).then(() => showToast(`Curado ${p.name}`));
      case 'freeze':   return api('freeze',           p.id, true ).then(() => showToast(`Freeze ON ${p.name}`));
      case 'unfreeze': return api('freeze',           p.id, false).then(() => showToast(`Freeze OFF ${p.name}`));
      case 'spectate': return api('spectate',         p.id).then(() => showToast(`Spectate ${p.name}`));
      case 'inv':      return api('viewInventory',    p.id).then(() => showToast(`Inventario de ${p.name}`));
      case 'kick': {
        const reason = prompt(`Motivo del kick para ${p.name}:`, '');
        if (reason === null) return;
        return api('kick', p.id, reason || 'Sin motivo').then(() => showToast(`Kickeado ${p.name}`));
      }
    }
  }

  $('#players-search').addEventListener('input', renderPlayers);

  // ---------- Global action dispatcher ----------
  document.addEventListener('click', (e) => {
    const act = e.target.dataset && e.target.dataset.action;
    if (!act) return;
    switch (act) {
      case 'refresh-players': refreshPlayers(); break;
      case 'noclip-on':  api('noclip',   true ).then(() => showToast('Noclip activado')); break;
      case 'noclip-off': api('noclip',   false).then(() => showToast('Noclip desactivado')); break;
      case 'god-on':     api('godmode',  true ).then(() => showToast('Godmode ON')); break;
      case 'god-off':    api('godmode',  false).then(() => showToast('Godmode OFF')); break;
      case 'tp-coords': {
        const x = parseFloat($('#tp-x').value) || 0;
        const y = parseFloat($('#tp-y').value) || 0;
        const z = parseFloat($('#tp-z').value) || 72;
        api('teleportToCoords', x, y, z).then(() => showToast('TP a coordenadas'));
        break;
      }
      case 'tp-waypoint': api('teleportToWaypoint').then(() => showToast('TP al waypoint')); break;
      case 'self-revive': api('revive', me && me.id).then(() => showToast('Revivido'));  break;
      case 'self-heal':   api('heal',   me && me.id).then(() => showToast('Curado'));    break;
      case 'revive-all':  api('reviveAll').then(() => showToast('Servidor revivido'));   break;
      case 'veh-repair':  api('repairVehicle').then(() => showToast('Reparado'));        break;
      case 'veh-delete':  api('deleteVehicle').then(() => showToast('Vehículo borrado')); break;
      case 'veh-spawn-name': {
        const name = ($('#veh-name').value || '').trim();
        if (!name) return showToast('Introduce un nombre de vehículo');
        api('spawnVehicle', name).then(() => showToast(`Vehículo: ${name}`));
        break;
      }
      case 'wpn-give': {
        const t = parseInt($('#wpn-target').value, 10);
        const name = ($('#wpn-name').value || '').trim();
        const ammo = parseInt($('#wpn-ammo').value, 10) || 250;
        if (!t || !name) return showToast('Datos inválidos');
        api('giveWeapon', t, name, ammo).then(() => showToast(`Arma ${name} → ${t}`));
        break;
      }
      case 'wpn-remove-all': {
        const t = parseInt($('#wpn-target').value, 10);
        if (!t) return showToast('Elige jugador');
        api('removeWeapons', t).then(() => showToast(`Armas quitadas a ${t}`));
        break;
      }
      case 'money-give':   moneyOp('giveMoney');   break;
      case 'money-remove': moneyOp('removeMoney'); break;
      case 'item-give':    itemOp('giveItem');     break;
      case 'item-remove':  itemOp('removeItem');   break;
      case 'inv-view': {
        const t = parseInt($('#inv-target').value, 10);
        if (!t) return showToast('Elige jugador');
        api('viewInventory', t).then(() => showToast(`Inventario de ID ${t}`));
        break;
      }
      case 'time-set': {
        const h = parseInt($('#time-h').value, 10);
        const m = parseInt($('#time-m').value, 10) || 0;
        api('setTime', h, m).then(() => showToast(`Hora ${h}:${m}`));
        break;
      }
      case 'time-day':   api('setTime', 12, 0).then(() => showToast('Día')); break;
      case 'time-night': api('setTime', 23, 0).then(() => showToast('Noche')); break;
      case 'logs-refresh': refreshLogs(); break;
      case 'logs-clear':
        if (!confirm('¿Limpiar todos los logs?')) return;
        api('clearLogs').then(() => { showToast('Logs limpiados'); refreshLogs(); });
        break;
      case 'announce': {
        const txt = ($('#announce-text').value || '').trim();
        if (!txt) return showToast('Escribe el mensaje');
        api('announce', txt).then(() => showToast('Anuncio enviado'));
        break;
      }
      case 'dm-send': {
        const t = parseInt($('#dm-target').value, 10);
        const txt = ($('#dm-text').value || '').trim();
        if (!t || !txt) return showToast('Datos inválidos');
        api('dm', t, txt).then(() => showToast('DM enviado'));
        break;
      }
    }
  });

  function moneyOp(fn) {
    const t = parseInt($('#money-target').value, 10);
    const a = $('#money-account').value;
    const n = parseFloat($('#money-amount').value) || 0;
    if (!t || !a || n <= 0) return showToast('Datos inválidos');
    api(fn, t, a, n).then(() => showToast(`${fn === 'giveMoney' ? '+' : '-'}${n} ${a} -> ${t}`));
  }
  function itemOp(fn) {
    const t = parseInt($('#item-target').value, 10);
    const name = ($('#item-name').value || '').trim();
    const n = parseInt($('#item-count').value, 10) || 1;
    if (!t || !name) return showToast('Datos inválidos');
    api(fn, t, name, n).then(() => showToast(`${fn === 'giveItem' ? '+' : '-'}${name} x${n}`));
  }

  // ---------- Selects de jugadores ----------
  function refreshPlayerSelects() {
    const selects = ['#money-target', '#item-target', '#inv-target', '#wpn-target', '#dm-target'];
    selects.forEach(sel => {
      const el = $(sel);
      if (!el) return;
      const prev = el.value;
      el.innerHTML = '';
      players.forEach(p => {
        const o = document.createElement('option');
        o.value = p.id;
        o.textContent = `[${p.id}] ${p.name}`;
        el.appendChild(o);
      });
      if (prev) el.value = prev;
    });
    const accEl = $('#money-account');
    if (accEl && accEl.options.length === 0) {
      ['cash', 'bank', 'black_money'].forEach(a => {
        const o = document.createElement('option'); o.value = a; o.textContent = a; accEl.appendChild(o);
      });
    }
  }

  // ---------- Vehicles ----------
  function loadVehicles() {
    return fetch('vehicles.json').then(r => r.json()).then(data => {
      vehiclesData = data;
      const sel = $('#veh-cat');
      sel.innerHTML = '';
      const all = document.createElement('option'); all.value = 'all'; all.textContent = 'Todos'; sel.appendChild(all);
      (data.categories || []).forEach(c => {
        const o = document.createElement('option'); o.value = c; o.textContent = c; sel.appendChild(o);
      });
      sel.addEventListener('change', renderVehicles);
      $('#veh-search').addEventListener('input', renderVehicles);
      renderVehicles();
    }).catch(() => { /* ignore */ });
  }

  function renderVehicles() {
    const cat = ($('#veh-cat').value) || 'all';
    const s = ($('#veh-search').value || '').toLowerCase();
    const grid = $('#veh-grid');
    grid.innerHTML = '';
    (vehiclesData.vehicles || [])
      .filter(v => cat === 'all' || v.category === cat)
      .filter(v => !s || v.model.toLowerCase().includes(s) || (v.name || '').toLowerCase().includes(s))
      .slice(0, 400)
      .forEach(v => {
        const div = document.createElement('div');
        div.className = 'veh-card';
        div.innerHTML = `<div class="name">${escapeHtml(v.name || v.model)}</div>
                         <div class="model">${escapeHtml(v.model)}</div>`;
        div.addEventListener('click', () => {
          api('spawnVehicle', v.model).then(() => showToast(`Vehículo: ${v.model}`));
        });
        grid.appendChild(div);
      });
  }

  // ---------- Weapons quick ----------
  function renderQuickWeapons() {
    const row = $('#wpn-quick');
    row.innerHTML = '';
    QUICK_WEAPONS.forEach(w => {
      const b = document.createElement('button');
      b.className = 'btn';
      b.textContent = w.name;
      b.addEventListener('click', () => {
        $('#wpn-name').value = w.model;
        const t = parseInt($('#wpn-target').value, 10);
        if (!t) return showToast('Elige jugador');
        const ammo = parseInt($('#wpn-ammo').value, 10) || 250;
        api('giveWeapon', t, w.model, ammo).then(() => showToast(`${w.name} → ${t}`));
      });
      row.appendChild(b);
    });
  }

  // ---------- Weather / Time ----------
  function renderWeather() {
    const row = $('#weather-row');
    row.innerHTML = '';
    WEATHERS.forEach(w => {
      const b = document.createElement('button');
      b.className = 'btn';
      b.textContent = w;
      b.addEventListener('click', () => {
        api('setWeather', w).then(() => showToast(`Clima: ${w}`));
      });
      row.appendChild(b);
    });
  }

  // ---------- Logs ----------
  function refreshLogs() {
    const cat = $('#logs-cat').value || 'all';
    const search = $('#logs-search').value || '';
    api('getLogs', { category: cat, search }).then(resp => {
      const logs = (resp && resp.result && resp.result[0]) || [];
      const body = $('#logs-body');
      body.innerHTML = '';
      logs.forEach(l => {
        const tr = document.createElement('tr');
        tr.innerHTML = `<td>${escapeHtml(l.time || '')}</td>
          <td>${escapeHtml(l.category || '')}</td>
          <td>${l.player ? `[${l.player}] ${escapeHtml(l.playerName || '')}` : '—'}</td>
          <td>${escapeHtml(l.msg || '')}</td>`;
        body.appendChild(tr);
      });
    });
  }

  function setupLogsCategories() {
    const sel = $('#logs-cat');
    sel.innerHTML = '';
    const all = document.createElement('option'); all.value = 'all'; all.textContent = 'Todas'; sel.appendChild(all);
    ['admin', 'kill', 'robbery', 'money', 'item', 'connect', 'chat'].forEach(c => {
      const o = document.createElement('option'); o.value = c; o.textContent = c; sel.appendChild(o);
    });
    sel.addEventListener('change', refreshLogs);
    $('#logs-search').addEventListener('input', () => {
      clearTimeout(refreshLogs._t);
      refreshLogs._t = setTimeout(refreshLogs, 300);
    });
  }

  // ---------- Inventario fallback ----------
  function showInventory(targetId, items) {
    $('#inv-fallback').classList.remove('hidden');
    const body = $('#inv-body');
    body.innerHTML = '';
    (items || []).forEach(it => {
      if (!it) return;
      const name  = it.name  || it.label || it.item || '';
      const count = it.count || it.amount || it.quantity || 1;
      const meta  = it.metadata || it.info || {};
      const tr = document.createElement('tr');
      tr.innerHTML = `<td>${escapeHtml(name)}</td><td>${count}</td><td><code>${escapeHtml(JSON.stringify(meta))}</code></td>`;
      body.appendChild(tr);
    });
    switchTab('inventory');
  }

  // ---------- NUI listener ----------
  window.addEventListener('message', (e) => {
    const msg = e.data || {};
    if (msg.action === 'open') {
      root.classList.remove('hidden');
    } else if (msg.action === 'close') {
      root.classList.add('hidden');
    } else if (msg.action === 'me') {
      me = msg.data || {};
      $('#me').textContent = `ID ${me.id} · ${me.framework || ''} · ${me.inventory || ''}`;
    } else if (msg.action === 'players') {
      players = msg.data || [];
      renderPlayers();
      refreshPlayerSelects();
    } else if (msg.action === 'showInventory') {
      showInventory(msg.target, msg.items || []);
    }
  });

  // ---------- Utils ----------
  function escapeHtml(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;').replace(/'/g, '&#039;');
  }

  // ---------- Init ----------
  setupLogsCategories();
  loadVehicles();
  renderQuickWeapons();
  renderWeather();
})();
