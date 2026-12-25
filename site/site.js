'use strict';

const root = document.documentElement;
root.classList.add('js');

const themeButton = document.querySelector('.theme-button');
const systemTheme = matchMedia('(prefers-color-scheme: dark)');
let preferredTheme;
try { preferredTheme = localStorage.getItem('tivvel-theme'); } catch { /* Storage is optional. */ }

function applyTheme() {
  const dark = preferredTheme === 'dark' || (preferredTheme !== 'light' && systemTheme.matches);
  root.dataset.theme = dark ? 'dark' : 'light';
  document.getElementById('dark-theme').media = dark ? 'all' : 'not all';
  const action = dark ? themeButton.dataset.light : themeButton.dataset.dark;
  themeButton.setAttribute('aria-label', action);
  themeButton.title = action;
  themeButton.querySelector('use').setAttribute('href', dark ? '#i-moon' : '#i-sun');
}
applyTheme();
systemTheme.addEventListener('change', applyTheme);
themeButton.addEventListener('click', () => {
  preferredTheme = root.dataset.theme === 'dark' ? 'light' : 'dark';
  try { localStorage.setItem('tivvel-theme', preferredTheme); } catch { /* Keep the choice for this visit. */ }
  applyTheme();
});

const poses = [...document.querySelectorAll('.signal-grid li')].map(card => ({
  key: card.dataset.tone,
  label: card.querySelector('h3').textContent.trim(),
  image: card.querySelector('img').src
}));
const frame = document.getElementById('pet');
const stage = document.getElementById('stage');
const poster = document.getElementById('pose-poster');
const originalPortrait = poster.src;
const stateLabel = document.getElementById('current-state');
const number = document.getElementById('state-position');
const badge = document.getElementById('play-status');
const motionButton = document.querySelector('.motion-button');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
let position = 0;
let paused = reducedMotion.matches;
let visible = true;
let failed = false;
let model;

function selectState(offset) {
  position = (position + offset + poses.length) % poses.length;
  const pose = poses[position];
  stage.dataset.pose = pose.key;
  const dot = stateLabel.querySelector('.state-dot');
  dot.dataset.tone = pose.key;
  stateLabel.replaceChildren(dot, pose.label);
  number.textContent = (position + 1).toLocaleString(root.lang);
  poster.src = position === 0 ? originalPortrait : pose.image;
  model?.setState(pose.key);
}

function updateMotionControls() {
  const active = Boolean(model) && !paused;
  stage.classList.toggle('has-live', active);
  badge.classList.toggle('is-live', active);
  badge.lastElementChild.textContent = active ? badge.dataset.live : badge.dataset.still;
  const action = paused ? motionButton.dataset.play : motionButton.dataset.pause;
  motionButton.setAttribute('aria-label', action);
  motionButton.title = action;
  motionButton.querySelector('use').setAttribute('href', paused ? '#i-play' : '#i-pause');
  motionButton.hidden = failed || reducedMotion.matches || (!paused && !model);
}

function syncRenderer() {
  const shouldRun = visible && !document.hidden && !paused && !failed;
  if (shouldRun && !frame.hasAttribute('src')) {
    const url = new URL(frame.dataset.src, document.baseURI);
    url.searchParams.set('state', poses[position].key);
    url.searchParams.set('size', Math.round(frame.getBoundingClientRect().width));
    frame.src = url.href;
  } else if (!shouldRun && frame.hasAttribute('src')) {
    model = undefined;
    frame.removeAttribute('src');
  }
  updateMotionControls();
}

frame.addEventListener('load', () => {
  // Dropping src when offscreen releases the renderer and its animation loop.
  if (!frame.hasAttribute('src')) return;
  try {
    if (frame.contentWindow.location.href === 'about:blank') return;
    model = frame.contentWindow.pet;
    if (model) {
      frame.contentWindow.dispatchEvent(new Event('resize'));
      model.setState(poses[position].key);
      frame.contentDocument.querySelector('canvas').addEventListener('webglcontextlost', () => {
        failed = true;
        syncRenderer();
      }, { once: true });
    }
  } catch { model = undefined; }
  failed = !model;
  syncRenderer();
});

document.getElementById('previous').addEventListener('click', () => selectState(-1));
document.getElementById('next').addEventListener('click', () => selectState(1));
motionButton.addEventListener('click', () => {
  paused = !paused;
  syncRenderer();
});
reducedMotion.addEventListener('change', () => {
  paused = reducedMotion.matches;
  syncRenderer();
});
document.addEventListener('visibilitychange', syncRenderer);
if ('IntersectionObserver' in window) {
  new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
    syncRenderer();
  }).observe(stage);
}
selectState(0);
syncRenderer();
