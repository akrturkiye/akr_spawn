'use strict';

const $ = id => document.getElementById(id);
let ui;
let place = 0;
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

function choose(index) {
    if (pending) return;
    const rows = $('places').children;
    place = index;
    for (let i = 0; i < rows.length; i++) rows[i].setAttribute('aria-pressed', i === index);
    rows[index].scrollIntoView({block: 'nearest'});
    $('locationCount').textContent = (index + 1) + ' / ' + rows.length;
    $('notice').textContent = '';
    post('map', {index: index + 1}).catch(() => {
        if (!pending && !document.body.hidden && place === index) fail();
    });
}

async function settle(back) {
    if (pending || document.body.hidden) return;
    pending = true;
    $('map').inert = true;
    try {
        if (!await post('map', back ? {back: true} : {index: place + 1, confirm: true})) fail();
    } catch { fail(); }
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
    document.body.hidden = data.type === 'close';
    $('places').replaceChildren();
    pending = false;
    $('map').inert = false;
    if (document.body.hidden) return;
    $('brand').textContent = data.brand;
    data.markers.forEach((point, index) => {
        const row = $('slot').content.firstElementChild.cloneNode(true);
        row.querySelector('strong').textContent = point.label;
        row.querySelector('small').textContent = point.key === 'last' ? ui.last
            : point.property ? ui.property : ui.city;
        row.onclick = () => choose(index);
        $('places').append(row);
    });
    choose(0);
});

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
