const activityFilter = document.querySelector('[data-activity-filter]');
const activityTypeSelect = activityFilter.querySelector('select');
const activityLists = [...document.querySelectorAll('[data-activity-list]')].map(list => ({
  items: [...list.querySelectorAll('[data-activity-type]')],
  emptyMessage: list.querySelector('[data-no-activities]'),
}));

function filterActivities(type) {
  for (const { items, emptyMessage } of activityLists) {
    let hasMatches = false;
    for (const item of items) {
      const matches = type === '' || item.dataset.activityType === type;
      item.hidden = !matches;
      if (matches) hasMatches = true;
    }
    emptyMessage.hidden = hasMatches;
  }
}

activityTypeSelect.addEventListener('change', () => filterActivities(activityTypeSelect.value));
filterActivities(activityTypeSelect.value);
activityFilter.hidden = false;
