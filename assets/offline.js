const offlineStatus = document.querySelector('[data-offline-status]');

if (window.isSecureContext && /^https?:$/.test(location.protocol) && 'serviceWorker' in navigator) {
  const workerUrl = new URL('sw.js', document.baseURI);
  const updateOfflineStatus = () => {
    offlineStatus.hidden = navigator.serviceWorker.controller?.scriptURL !== workerUrl.href;
  };

  navigator.serviceWorker.addEventListener('controllerchange', updateOfflineStatus);
  updateOfflineStatus();
  navigator.serviceWorker.register(workerUrl, { updateViaCache: 'none' })
    .catch(error => console.warn('No se pudo preparar el programa sin conexión.', error));
}
