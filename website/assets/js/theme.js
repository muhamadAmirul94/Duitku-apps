// Applies the saved or system colour theme before the page paints. The choice stays in this browser only.
(function () {
  var t = null;
  try { t = localStorage.getItem('mb-theme'); } catch (e) {}
  if (t !== 'light' && t !== 'dark') t = window.matchMedia && matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  document.documentElement.setAttribute('data-theme', t);
  document.documentElement.classList.add('js');
})();
