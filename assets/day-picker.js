const dayLinks = [...document.querySelectorAll('[data-day-picker] a[href]')];
const days = dayLinks.map(link => ({
  link,
  section: document.getElementById(link.hash.slice(1)),
}));

function showDay(hash) {
  const selected = days.find(day => day.link.hash === hash) || days[0];

  for (const day of days) {
    day.section.hidden = day !== selected;
    if (day === selected) {
      day.link.setAttribute('aria-current', 'location');
    } else {
      day.link.removeAttribute('aria-current');
    }
  }
}

function isPlainClick(event) {
  return event.button === 0 && !event.metaKey && !event.ctrlKey && !event.shiftKey && !event.altKey;
}

for (const { link } of days) {
  link.addEventListener('click', event => {
    if (!isPlainClick(event)) return;

    event.preventDefault();
    if (location.hash !== link.hash) history.pushState(null, '', link.hash);
    showDay(link.hash);
  });
}

window.addEventListener('hashchange', () => showDay(location.hash));

showDay(location.hash);
