const RESOURCE = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'ascend-hud';

/** Asks Lua for something. */
const post = (name, data = {}) =>
    fetch(`https://${RESOURCE}/${name}`, { method: 'POST', body: JSON.stringify(data) })
        .then((response) => response.json())
        .catch(() => null);

const byId = (id) => document.getElementById(id);

const create = (tag, className = '', text = '') => {
    const element = document.createElement(tag);
    element.className = className;
    element.textContent = text;
    return element;
};

// What Lua told, kept to draw again when a setting changes.
let settings = {};
let unit = 'MPH';
let maxSpeed = 160;
let status = null;
let vehicle = null;
let map = null;

// Icons -------------------------------------------------------------------------------------------

const ICONS = {
    microphone: 'M12 15a4 4 0 0 0 4-4V6a4 4 0 0 0-8 0v5a4 4 0 0 0 4 4zm6.5-4h-2a4.5 4.5 0 0 1-9 0h-2a6.5 6.5 0 0 0 5.5 6.4V20H8v2h8v-2h-3v-2.6A6.5 6.5 0 0 0 18.5 11z',
    headset: 'M12 3a9 9 0 0 0-9 9v5a3 3 0 0 0 3 3h2v-8H5a7 7 0 0 1 14 0h-3v8h2a3 3 0 0 0 3-3v-5a9 9 0 0 0-9-9z',
    heart: 'M12 21 3.7 12.6a5.3 5.3 0 0 1 7.5-7.5l.8.8.8-.8a5.3 5.3 0 0 1 7.5 7.5z',
    shield: 'M12 2 4 5v6c0 5.2 3.4 9.4 8 11 4.6-1.6 8-5.8 8-11V5z',
    hunger: 'M4 10a8 6 0 0 1 16 0zM3 12h18v2.5H3zM4 16.5h16V18a3 3 0 0 1-3 3H7a3 3 0 0 1-3-3z',
    thirst: 'M12 2.5S5 10.7 5 15a7 7 0 0 0 14 0c0-4.3-7-12.5-7-12.5z',
    stress: 'M13.5 2 5 13.5h5.5L9 22l9.5-12.5H13z',
    lungs: 'M11 3h2v7.5l2 1.5V8.5a1.5 1.5 0 0 1 3 0C20.5 11 22 15 22 18.5c0 2-1.4 2.8-3.2 2.3C16.5 20 15 19 15 17v-2.6l-3-2.2-3 2.2V17c0 2-1.5 3-3.8 3.8C3.4 21.3 2 20.5 2 18.5 2 15 3.5 11 6 8.5a1.5 1.5 0 0 1 3 0V12l2-1.5z',
    armed: 'M2 6h19v2h1v3h-9.5l-1 3H9l-2 5.5H2.5L5 11H2z',
    engine: 'M8 5h8v2h-3v2h3l2 2v2h2v-2h2v8h-2v-2h-2v2h-7l-3-3H6v-2H4v3H2v-8h2v3h2v-2l2-1h3V7H8z',
    harness: 'M9 6a3 3 0 1 1 6 0 3 3 0 0 1-6 0zM5 21c0-6 1.5-10 7-10s7 4 7 10h-3l-4-5-4 5z',
    cruise: 'M12 4A10 10 0 0 0 2 14c0 2 .6 4 1.7 5.5h16.6A10 10 0 0 0 12 4zm1.5 11.5a2 2 0 0 1-3-2.6L17 8z',
    nitro: 'M13 2s1 4-2 7-5 4.5-5 8a6 6 0 0 0 12 0c0-3-1.5-5-1.5-5s-.5 2-2 2.5C16 10 15.5 5 13 2z',
    dev: 'm4 5 7 7-7 7-1.8-1.8L7.4 12 2.2 6.8zM12 17h10v2.5H12z',
    fuel: 'M4 3h9v8h1.5a2 2 0 0 1 2 2v4a1 1 0 0 0 2 0V10l-3-3L17 5.5l4 4V17a3 3 0 0 1-6 0v-4H13v8H4zm2 2v4h5V5z',
    seatbelt: 'M12 2a3.2 3.2 0 1 0 0 6.4A3.2 3.2 0 0 0 12 2zM5.5 20v-6a4.5 4.5 0 0 1 4.5-4.5h1L18.5 20zM13.6 9.5H14a4.5 4.5 0 0 1 4.5 4.5v2.5z',
    list: 'M3 5h3v3H3zm5 0h13v3H8zM3 10.5h3v3H3zm5 0h13v3H8zM3 16h3v3H3zm5 0h13v3H8z',
};

const icon = (name) => `<svg class="icon" viewBox="0 0 24 24"><path d="${ICONS[name]}"/></svg>`;

// Rings and gauges --------------------------------------------------------------------------------
// A circle with this radius is 100 long: the length of its dash is a percentage.

const RADIUS = 15.9155;

/** A ring, or a gauge when it starts at an angle and fills only a part of the circle. */
const arc = (angle, part, hasCenter) => `
    <svg class="arc" viewBox="0 0 36 36">
        ${hasCenter ? '<circle class="arc-center" cx="18" cy="18" r="16"/>' : ''}
        <g transform="rotate(${angle - 90} 18 18)">
            <circle class="arc-track" cx="18" cy="18" r="${RADIUS}" stroke-dasharray="${part} 100"/>
            <circle class="arc-value" cx="18" cy="18" r="${RADIUS}" stroke-dasharray="0 100"/>
        </g>
    </svg>`;

const clamp = (value, min, max) => Math.min(max, Math.max(min, value));

const setArc = (element, percent, part = 100) => {
    const length = (clamp(percent, 0, 100) * part) / 100;
    element.querySelector('.arc-value').setAttribute('stroke-dasharray', `${length} 100`);
};

const RED = '#ff0000';

/** Each ring: is it shown, its percentage, its color. `s` is the status, `v` the vehicle or null. */
const RINGS = [
    {
        icon: (s) => (s.voice?.radio ? 'headset' : 'microphone'),
        shown: (s) => Boolean(s.voice),
        value: (s) => (s.voice.range / 3) * 100,
        color: (s) => (s.voice.radioActive ? '#d64763' : s.voice.talking ? '#ffff3e' : '#ffffff'),
    },
    {
        icon: () => 'heart',
        shown: (s) => settings.alwaysHealth || s.dead || s.health < 100,
        value: (s) => (s.dead ? 100 : s.health),
        color: (s) => (s.dead ? RED : '#3fa554'),
    },
    {
        icon: () => 'shield',
        shown: (s) => settings.alwaysArmor || s.armor > 0,
        value: (s) => s.armor,
        color: (s) => (s.armor > 0 ? '#326dbf' : RED),
    },
    {
        icon: () => 'hunger',
        shown: (s) => settings.alwaysHunger || s.hunger < 100,
        value: (s) => s.hunger,
        color: (s) => (s.hunger <= 30 ? RED : '#dd6e14'),
    },
    {
        icon: () => 'thirst',
        shown: (s) => settings.alwaysThirst || s.thirst < 100,
        value: (s) => s.thirst,
        color: (s) => (s.thirst <= 30 ? RED : '#1a7cad'),
    },
    {
        icon: () => 'stress',
        shown: (s) => settings.alwaysStress || s.stress > 0,
        value: (s) => s.stress,
        color: () => RED,
    },
    {
        icon: () => 'lungs',
        shown: (s) => s.oxygen !== undefined && s.oxygen < 100,
        value: (s) => s.oxygen,
        color: () => 'rgb(138 168 189)',
    },
    {
        icon: () => 'armed',
        shown: (s) => s.armed,
        value: () => 100,
        color: () => 'rgb(255 72 133)',
    },
    {
        icon: () => 'engine',
        shown: (s, v) => v && (settings.alwaysEngine || v.engine < 95),
        value: (s, v) => v.engine,
        color: (s, v) => (v.engine <= 45 ? RED : v.engine <= 75 ? '#dd6e14' : '#3fa554'),
    },
    {
        icon: () => 'harness',
        shown: (s, v) => v && v.harness !== undefined,
        value: (s, v) => v.harness,
        color: () => 'rgb(182 72 255)',
    },
    {
        icon: () => 'cruise',
        shown: (s, v) => v && v.cruise,
        value: (s, v) => (v.speed / maxSpeed) * 100,
        color: () => 'rgb(255 72 133)',
    },
    {
        icon: () => 'nitro',
        shown: (s, v) => v && v.nitro !== undefined && (settings.alwaysNitro || v.nitro > 0),
        value: (s, v) => v.nitro,
        color: (s, v) => (v.nitroActive ? '#d64763' : 'rgb(255 72 133)'),
    },
    {
        icon: () => 'dev',
        shown: (s) => s.dev,
        value: () => 100,
        color: () => 'rgb(0 0 0)',
    },
];

for (const ring of RINGS) {
    ring.element = create('div', 'ring is-off');
    ring.element.innerHTML = `${arc(0, 100, true)}<span></span>`;
    byId('status').append(ring.element);
}

const drawRings = () => {
    if (!status) return;

    for (const ring of RINGS) {
        const isShown = Boolean(ring.shown(status, vehicle));
        ring.element.classList.toggle('is-off', !isShown);
        if (!isShown) continue;

        const name = ring.icon(status);
        if (ring.iconName !== name) {
            ring.iconName = name;
            ring.element.lastElementChild.innerHTML = icon(name);
        }

        ring.element.style.color = ring.color(status, vehicle);
        setArc(ring.element, ring.value(status, vehicle));
    }
};

// Vehicle -----------------------------------------------------------------------------------------

const SPEED_PART = 66;
const FUEL_PART = 69;
const ALTITUDE_PART = 75;
const MAX_ALTITUDE = 750;

const speedGauge = byId('gauge-speed');
const fuelGauge = byId('gauge-fuel');
const altitudeGauge = byId('gauge-altitude');

const buildGauges = () => {
    speedGauge.innerHTML = `${arc(-119, SPEED_PART)}<div class="gauge-text"><span>0</span><small>${unit}</small></div>`;
    fuelGauge.innerHTML = `${arc(-124, FUEL_PART)}${icon('fuel')}`;
    altitudeGauge.innerHTML = `${arc(-135, ALTITUDE_PART)}<div class="gauge-text"><span>0</span><small>ALT</small></div>`;
    byId('seatbelt').innerHTML = icon('seatbelt');
};

const drawVehicle = () => {
    byId('vehicle').hidden = !vehicle;
    if (!vehicle) return;

    const { speed, fuel, altitude, unbuckled } = vehicle;

    speedGauge.querySelector('span').textContent = speed;
    setArc(speedGauge, (speed / maxSpeed) * 100, SPEED_PART);

    fuelGauge.hidden = fuel === undefined;
    if (fuel !== undefined) {
        fuelGauge.style.color = fuel <= 20 ? RED : fuel <= 30 ? '#dd6e14' : '#fff';
        setArc(fuelGauge, fuel, FUEL_PART);
    }

    altitudeGauge.hidden = altitude === undefined;
    if (altitude !== undefined) {
        altitudeGauge.querySelector('span').textContent = altitude;
        setArc(altitudeGauge, (altitude / MAX_ALTITUDE) * 100, ALTITUDE_PART);
    }

    byId('seatbelt').hidden = !unbuckled;
};

// Minimap and compass -----------------------------------------------------------------------------

const drawMap = () => {
    const isShown = Boolean(map?.shown);

    document.body.classList.toggle('has-map', isShown);
    byId('map-border').hidden = !isShown || !settings.minimapBorder;
    if (!map) return;

    for (const side of ['left', 'right', 'bottom', 'top']) {
        document.documentElement.style.setProperty(`--map-${side}`, `${map[side]}vh`);
    }
};

const POINTS = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];

const buildCompass = () => {
    let marks = '';
    let letters = '';

    // From a quarter turn before north to a quarter turn after it, so both ends of the strip are drawn.
    for (let angle = -90; angle <= 450; angle += 45) {
        const name = POINTS[((angle + 360) % 360) / 45];
        const isHalf = name.length === 2;

        marks += `<rect x="${angle - 1.5}" y="0.5" width="3" height="${isHalf ? 9 : 20}"/>`;
        letters += `<text x="${angle}" y="22" class="${name === 'N' ? 'is-north' : isHalf ? 'is-half' : ''}">${name}</text>`;
    }

    byId('bezel').innerHTML = marks;
    byId('bearing').innerHTML = letters;
};

const drawCompass = (compass) => {
    byId('compass').hidden = !compass;
    if (!compass) return;

    byId('bezel').setAttribute('viewBox', `${compass.heading - 90} 0 180 24`);
    byId('bearing').setAttribute('viewBox', `${compass.heading - 90} 0 180 30`);
    byId('degrees').textContent = compass.heading;
};

const drawStreets = (streets) => {
    byId('street-left').textContent = streets.left ?? '';
    byId('street-right').textContent = streets.right ?? '';
};

// Money -------------------------------------------------------------------------------------------

const SHOW_MONEY = 3500;
const accounts = {};
const formatMoney = (value) => Math.abs(value).toLocaleString('en-US');

const showMoney = ({ type, amount, change }) => {
    const before = accounts[type];
    if (before) {
        clearTimeout(before.timer);
        before.element.remove();
    }

    const element = create('div', `account is-${type}`);
    element.append(create('span', 'sign', amount < 0 ? '-$ ' : '$ '), create('span', '', formatMoney(amount)));

    if (change) {
        const line = create('div', `change ${change > 0 ? 'is-plus' : 'is-minus'}`);
        line.append(create('span', 'sign', change > 0 ? '+ ' : '- '), create('span', '', formatMoney(change)));
        element.append(line);
    }

    // The cash stays above the bank.
    if (type === 'cash') byId('money').prepend(element);
    else byId('money').append(element);

    const account = { element };
    accounts[type] = account;
    account.timer = setTimeout(() => {
        element.classList.add('is-leaving');
        account.timer = setTimeout(() => {
            element.remove();
            delete accounts[type];
        }, 600);
    }, SHOW_MONEY);
};

// Sounds ------------------------------------------------------------------------------------------
// Made here, so there is no file to load: a list of notes [frequency, start, length].

const SOUNDS = {
    open: { setting: 'menuSounds', notes: [[440, 0, 0.08], [660, 0.07, 0.12]] },
    close: { setting: 'menuSounds', notes: [[660, 0, 0.08], [440, 0.07, 0.12]] },
    click: { setting: 'clickSounds', notes: [[900, 0, 0.04]] },
    reset: { setting: 'resetSounds', notes: [[300, 0, 0.1], [400, 0.1, 0.1], [520, 0.2, 0.15]] },
    fuel: { setting: 'lowFuelAlert', notes: [[880, 0, 0.12], [880, 0.2, 0.12]] },
};

const VOLUME = 0.06;
let audio;

const play = (name) => {
    const sound = SOUNDS[name];
    if (!sound || !settings[sound.setting]) return;

    audio ??= new AudioContext();

    for (const [frequency, start, length] of sound.notes) {
        const from = audio.currentTime + start;
        const oscillator = audio.createOscillator();
        const gain = audio.createGain();

        oscillator.type = 'triangle';
        oscillator.frequency.value = frequency;
        gain.gain.setValueAtTime(VOLUME, from);
        gain.gain.exponentialRampToValueAtTime(0.0001, from + length);

        oscillator.connect(gain).connect(audio.destination);
        oscillator.start(from);
        oscillator.stop(from + length);
    }
};

// Menu --------------------------------------------------------------------------------------------

const SECTIONS = [
    {
        title: 'Options',
        options: [
            ['minimapOnlyInVehicle', 'Show Minimap Only in Vehicle', 'Disabling this will always keep your minimap on your screen'],
            ['compassOnlyInVehicle', 'Show Compass Only in Vehicle', 'Disabling this will always keep your compass on your screen'],
            ['compassFollowCam', 'Show Compass Follow Cam', 'Disabling this will make the compass follow your character instead of your mouse'],
        ],
    },
    {
        title: 'Notifications',
        options: [
            ['menuSounds', 'Menu Sound Effects Enabled'],
            ['resetSounds', 'Reset Hud Sound Effects Enabled'],
            ['clickSounds', 'GUI Sound Effects Enabled'],
            ['lowFuelAlert', 'Low Fuel Alert Enabled', 'Needs a fuel script on the server'],
            ['cinematicMessages', 'Cinematic Mode Notifications Enabled'],
        ],
    },
    {
        title: 'Status',
        options: [
            ['alwaysHealth', 'Show Health always'],
            ['alwaysArmor', 'Show Armor always'],
            ['alwaysHunger', 'Show Hunger always'],
            ['alwaysThirst', 'Show Thirst always'],
            ['alwaysStress', 'Show Stress always'],
        ],
    },
    {
        title: 'Vehicle',
        options: [
            ['smoothSpeedometer', 'Smooth Speedometer', 'Keeps your speedometer in real time, but is more demanding on your machine'],
            ['minimap', 'Minimap Enabled'],
            ['minimapBorder', 'Minimap Borders Enabled'],
            ['alwaysEngine', 'Show Engine always'],
            ['alwaysNitro', 'Show Nitro always', 'Needs a nitro script on the server'],
        ],
    },
    {
        title: 'Compass',
        options: [
            ['smoothCompass', 'Smooth Compass', 'Keeps your compass in real time, but is more demanding on your machine'],
            ['compass', 'Compass Enabled'],
            ['streets', 'Show Places and Waypoint Enabled', 'The name of the place on the left, the distance of your waypoint on the right'],
            ['pointer', 'Show Compass Pointer Enabled'],
            ['degrees', 'Show Compass Degrees Enabled'],
        ],
    },
];

const checkboxes = {};
const menu = byId('menu');

const addOption = (parent, label, hint, onChange) => {
    const option = create('label', 'option');
    const checkbox = create('input');
    const text = create('div');

    checkbox.type = 'checkbox';
    checkbox.addEventListener('change', () => onChange(checkbox.checked));

    text.append(create('div', '', label));
    if (hint) text.append(create('p', 'hint', hint));

    option.append(checkbox, text);
    parent.append(option);
    return checkbox;
};

const addSection = (title) => {
    const section = create('section', 'section');
    section.append(create('h2', '', title));
    byId('panel').append(section);
    return section;
};

const addButton = (parent, label, hint, onClick) => {
    const button = create('button', '', label);
    button.addEventListener('click', onClick);
    parent.append(button, create('p', 'hint', hint));
};

/** Draws everything again with the settings of the player. */
const applySettings = (next) => {
    if (next) settings = next;

    for (const name of Object.keys(settings)) checkboxes[name].checked = settings[name];

    byId('pointer').style.visibility = settings.pointer ? 'visible' : 'hidden';
    byId('degrees').hidden = !settings.degrees;
    byId('street-left').hidden = !settings.streets;
    byId('street-right').hidden = !settings.streets;

    drawRings();
    drawMap();
};

const closeMenu = () => {
    if (menu.hidden) return;

    menu.hidden = true;
    play('close');
    post('close');
};

const buildMenu = () => {
    const reset = addSection('Reset Hud');
    const logo = create('img', 'logo');
    logo.src = 'ascend-logo.png';
    reset.prepend(logo);

    addButton(reset, 'Reset Settings', 'Puts all your settings back to default.', async () => {
        play('reset');
        applySettings(await post('reset'));
    });
    addButton(reset, 'Reset Hud', "If your hud is acting up, give it a good ol' reset! Or you can do /resethud", () => {
        play('reset');
        menu.hidden = true;
        post('restart');
    });

    for (const { title, options } of SECTIONS) {
        const section = addSection(title);

        for (const [name, label, hint] of options) {
            checkboxes[name] = addOption(section, label, hint, (isOn) => {
                settings[name] = isOn;
                play('click');
                applySettings();
                post('save', settings);
            });
        }
    }

    checkboxes.cinematic = addOption(addSection('Cinematic Mode'), 'Enabled', 'Or you can do /cinematic', (isOn) => {
        play('click');
        post('cinematic', { on: isOn });
    });

    byId('tab-icon').innerHTML = icon('list');
};

addEventListener('keyup', (event) => {
    if (event.key === 'Escape') closeMenu();
});

// Messages of Lua ---------------------------------------------------------------------------------

const RESTART_DELAY = 400; // the sound ends first

/** Shows an effect for some milliseconds. */
const flash = (id, ms) => {
    byId(id).classList.add('is-on');
    setTimeout(() => byId(id).classList.remove('is-on'), ms);
};

const HANDLERS = {
    state: ({ visible, cinematic }) => {
        byId('hud').hidden = !visible;
        document.body.classList.toggle('is-cinematic', cinematic);
    },
    status: (data) => {
        status = data;
        drawRings();
    },
    vehicle: (data) => {
        vehicle = data || null;
        drawVehicle();
        drawRings();
    },
    map: (data) => {
        map = data;
        drawMap();
    },
    compass: drawCompass,
    streets: drawStreets,
    money: showMoney,
    sound: play,
    stress: (ms) => flash('stress', ms),
    blackout: (ms) => flash('blackout', ms),
    open: (data) => {
        applySettings(data.settings);
        checkboxes.cinematic.checked = data.cinematic;
        menu.hidden = false;
        play('open');
    },
    close: () => {
        menu.hidden = true;
    },
    restart: () => setTimeout(() => location.reload(), RESTART_DELAY),
};

addEventListener('message', ({ data }) => HANDLERS[data?.action]?.(data.data));

buildCompass();
buildMenu();
buildGauges();

post('ready').then((answer) => {
    if (!answer) return;

    unit = answer.unit;
    maxSpeed = answer.maxSpeed;
    buildGauges();
    applySettings(answer.settings);
});
