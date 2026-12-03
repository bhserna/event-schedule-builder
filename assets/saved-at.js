const savedAt = document.querySelector('[data-saved-at]');
if (savedAt) {
  const instant = new Date(savedAt.dateTime);
  if (!Number.isNaN(instant.getTime())) {
    savedAt.textContent = new Intl.DateTimeFormat(document.documentElement.lang, {
      year: 'numeric',
      month: 'long',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
      hourCycle: 'h23',
    }).format(instant);
  }
}
