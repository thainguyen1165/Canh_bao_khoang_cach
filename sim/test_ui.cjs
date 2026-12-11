// Exercise the actual dashboard script with a minimal DOM and HTTP stand-in.
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const html = fs.readFileSync('gui/index.html', 'utf8');
const script = html.match(/<script>([\s\S]*?)<\/script>/)[1];
const elements = new Map();
function element(id) {
  if (!elements.has(id)) elements.set(id, {
    value: id === '#speed' ? '60' : '80', checked: false,
    style: { setProperty() {} }, dataset: {}, handlers: {},
    addEventListener(event, fn) { this.handlers[event] = fn; },
    querySelector() { return this.span ??= {}; },
  });
  return elements.get(id);
}
const signals = Array.from({length: 5}, (_, i) => element('signal' + i));
let pending, request, response;
const context = vm.createContext({
  document: {
    querySelector: element, querySelectorAll: () => signals,
    documentElement: element('root'),
  },
  window: { addEventListener() {} },
  setTimeout: fn => { pending = fn; }, clearTimeout() {},
  fetch: async url => { request = url; return {ok: true, json: async () => response}; },
});
vm.runInContext(script, context);
(async () => {
  response = {level: 0, valid: true, outputs: [true,false,false,false,false], distance_m: 80, speed_kmh: 60};
  await pending();
  assert.equal(request, '/api/measure?distance=80&speed=60&no_data=0');
  assert.equal(element('#status').textContent, 'An toàn');
  element('#speed').value = '100';
  element('#slider').value = '34';
  element('#speed').handlers.change();
  response = {level: 2, valid: true, outputs: [false,false,true,true,true], distance_m: 34, speed_kmh: 100};
  await pending();
  assert.equal(request, '/api/measure?distance=34&speed=100&no_data=0');
  assert.equal(element('#status').textContent, 'Phanh tự động');
  assert.equal(signals[4].dataset.on, true);
  assert.match(element('#thresholds').textContent, /Phanh < 35 m/);
  element('#no-echo').checked = true;
  element('#no-echo').handlers.change();
  response = {level: 3, valid: false, outputs: [false,true,true,false,false]};
  await pending();
  assert.equal(element('#status').textContent, 'Lỗi dữ liệu');
  assert.equal(signals[4].dataset.on, false);
  assert.match(request, /no_data=1$/);
  console.log('PASS: dashboard initial sample, speed change, braking, missing data');
})().catch(error => { console.error(error); process.exitCode = 1; });
