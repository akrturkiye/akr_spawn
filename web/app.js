'use strict';

const $ = id => document.getElementById(id);
let ui;
let session, highlightFrame;
let place = -1;
let pending = false;

async function post(route, data = {}) {
    const response = await fetch('https://' + GetParentResourceName() + '/' + route, {
        method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data)
    });
    return response.json();
}

function fail() {
    pending = false;
    $('map').inert = false;
    if (ui) $('notice').textContent = ui.error;
}

function choose(index, initial = false) {
    if (pending || index === place) return;
    const rows = $('places').children;
    if (!rows[index]) return;
    rows[place]?.setAttribute('aria-pressed', 'false');
    place = index;
    rows[index].setAttribute('aria-pressed', 'true');
    rows[index].scrollIntoView({block: 'nearest'});
    $('locationCount').textContent = (index + 1) + ' / ' + rows.length;
    $('notice').textContent = '';
    // Lua has already highlighted the initial marker. Only send the final move per frame.
    if (initial || highlightFrame != null) return;
    highlightFrame = requestAnimationFrame(async () => {
        highlightFrame = null;
        const current = session, selected = place;
        const ok = await post('map', {session: current, index: selected + 1}).catch(() => false);
        if (!ok && session === current && !pending && place === selected) fail();
    });
}

async function settle(back) {
    if (pending || document.body.hidden) return;
    cancelAnimationFrame(highlightFrame);
    highlightFrame = null;
    const current = session;
    pending = true;
    $('map').inert = true;
    const action = back ? {session, back: true} : {session, index: place + 1, confirm: true};
    const ok = await post('map', action).catch(() => false);
    if (!ok && session === current) fail();
}

function setLocale(data) {
    document.documentElement.lang = data.locale;
    ui = data.ui;
    document.title = ui.title;
    document.querySelector('h1').textContent = ui.title;
    $('places').setAttribute('aria-label', ui.places);
    $('return').textContent = ui.back;
    $('spawn').textContent = ui.spawn;
    $('controls').textContent = ui.controls;
}

window.addEventListener('message', ({data}) => {
    if (data?.type === 'locale') return setLocale(data);
    if (!ui || !['open', 'close'].includes(data?.type)) return;
    if (data.type === 'open' && (!Number.isInteger(data.session) || !Array.isArray(data.markers) || !data.markers.length)) return;
    cancelAnimationFrame(highlightFrame);
    highlightFrame = null;
    session = data.session;
    place = -1;
    document.body.hidden = data.type === 'close';
    pending = false;
    $('map').inert = false;
    if (document.body.hidden) return $('places').replaceChildren();
    $('brand').textContent = data.brand;
    const list = document.createDocumentFragment();
    data.markers.forEach((point, index) => {
        const row = $('slot').content.firstElementChild.cloneNode(true);
        row.querySelector('strong').textContent = point.label;
        row.querySelector('small').textContent = point.key === 'last' ? ui.last
            : point.property ? ui.property : ui.city;
        row.dataset.index = index;
        row.setAttribute('aria-pressed', 'false');
        list.append(row);
    });
    $('places').replaceChildren(list);
    choose((data.index || 1) - 1, true);
});

$('places').onclick = event => {
    const row = event.target.closest('.row');
    if (row) choose(Number(row.dataset.index));
};
$('spawn').onclick = () => settle(false);
$('return').onclick = () => settle(true);
document.addEventListener('keydown', e => {
    if (document.body.hidden || pending) return;
    const count = $('places').children.length;
    if (e.key === 'Escape') settle(true);
    else if (e.key === 'Enter' && e.target !== $('return')) settle(false);
    else if (e.key === 'ArrowDown') choose((place + 1) % count);
    else if (e.key === 'ArrowUp') choose((place + count - 1) % count);
    else return;
    e.preventDefault();
});
post('ready').catch(() => setTimeout(() => post('ready').catch(fail), 500));
