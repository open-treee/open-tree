//= require active_admin/base
//= require active_admin/searchable_select
//= require active_admin_sidebar

// Pages with running background jobs reload themselves, so their status and activity stay current.
document.addEventListener('DOMContentLoaded', () => {
  const refresh = document.querySelector('[data-auto-refresh]');
  if (refresh) setTimeout(() => window.location.reload(), Number(refresh.dataset.autoRefresh));
});
