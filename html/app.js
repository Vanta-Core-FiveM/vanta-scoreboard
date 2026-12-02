// vanta-scoreboard page: shows what the server sent. Names come from players, so all text is set as text.
(() => {
    const IN_GAME = typeof GetParentResourceName === 'function';
    const $ = (id) => document.getElementById(id);
    const post = (name, data) => IN_GAME
        ? fetch(`https://${GetParentResourceName()}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {}) }).then((r) => r.json()).catch(() => ({}))
        : Promise.resolve({});

    const el = (tag, cls, text) => {
        const e = document.createElement(tag);
        if (cls) e.className = cls;
        if (text !== undefined) e.textContent = String(text);
        return e;
    };

    function open(d) {
        $('server').textContent = d.server || '';
        $('players').textContent = Number(d.players) || 0;
        $('max').textContent = `/ ${Number(d.maxPlayers) || 0}`;

        const jobs = $('jobs');
        jobs.textContent = '';
        (d.jobs || []).forEach((j) => {
            const row = el('div', 'sb__job' + (j.count ? '' : ' is-zero'));
            row.append(el('span', '', j.label), el('strong', 'v-num', Number(j.count) || 0));
            jobs.appendChild(row);
        });

        const acts = $('acts');
        acts.textContent = '';
        (d.activities || []).forEach((a) => {
            const row = el('div', 'sb__act');
            let state = ['ok', 'Available'];
            if (a.busy) state = ['busy', 'In progress'];
            else if ((Number(d.police) || 0) < (Number(a.minimumPolice) || 0)) state = ['no', `${a.minimumPolice} police`];
            row.append(el('span', '', a.label), el('span', `sb__state sb__state--${state[0]}`, state[1]));
            acts.appendChild(row);
        });

        const list = $('list');
        list.textContent = '';
        if (Array.isArray(d.list)) {
            d.list.forEach((p) => {
                const row = el('div', 'sb__row');
                if (p.id !== undefined && p.id !== null) row.appendChild(el('span', 'v-num', p.id));
                if (p.name) row.appendChild(el('span', '', p.name));
                list.appendChild(row);
            });
        }
        $('listWrap').classList.toggle('is-hidden', !Array.isArray(d.list));
        $('sb').classList.remove('is-hidden');
    }

    window.addEventListener('message', (e) => {
        const d = e.data || {};
        if (d.action === 'open') open(d.data || {});
        if (d.action === 'close') $('sb').classList.add('is-hidden');
    });

    if (IN_GAME) {
        post('vantaAccent').then((d) => { if (d && /^#[0-9a-f]{3,8}$/i.test(d.accent || '')) document.documentElement.style.setProperty('--v-accent', d.accent); });
    } else {
        document.body.style.background = 'radial-gradient(ellipse at 60% 40%, #64748b, #1e293b 60%, #0f172a)';
        open({
            server: 'Vanta Core', players: 37, maxPlayers: 64, police: 3,
            jobs: [{ label: 'Police', count: 3 }, { label: 'EMS', count: 2 }, { label: 'Mechanics', count: 0 }, { label: 'Taxi', count: 1 }],
            activities: [{ label: 'Bank Robbery', minimumPolice: 3, busy: true }, { label: 'Jewelery', minimumPolice: 2 }, { label: 'Pacific Bank', minimumPolice: 5 }],
            list: [{ id: 1, name: 'Jordan Vale' }, { id: 4, name: '<b>Sam</b> Cruz' }, { id: 12, name: 'Alex Moreno' }],
        });
    }
})();
