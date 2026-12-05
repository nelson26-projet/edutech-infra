fetch('/api/cours')
  .then(r => r.json())
  .then(data => {
    const ul = document.getElementById('cours');
    ul.replaceChildren();
    data.forEach(c => {
      const li = document.createElement('li');
      li.textContent = c.titre + ' (' + c.niveau + ')';
      ul.appendChild(li);
    });
  })
  .catch(() => {
    document.getElementById('cours').textContent = 'API indisponible';
  });
