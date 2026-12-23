const $ = id => document.getElementById(id);
async function load() {
  const products = await (await fetch('/api/products')).json();
  $('products').replaceChildren(...products.map(p => {
    const li = document.createElement('li');
    const btn = document.createElement('button');
    btn.textContent = 'Buy 1';
    btn.onclick = () => buy(p.id);
    li.append(`${p.name}: Rs ${p.price} (${p.stock} left) `, btn);
    return li;
  }));
  const orders = await (await fetch('/api/orders')).json();
  $('orders').replaceChildren(...orders.map(o => {
    const li = document.createElement('li');
    li.textContent = `#${o.id}: Rs ${o.total}, ${o.status}`;
    return li;
  }));
}
async function buy(id) {
  const res = await fetch('/api/orders', {
    method: 'POST',
    headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({email: $('email').value, product_id: id, quantity: 1})
  });
  const data = await res.json();
  $('msg').textContent = res.ok ? `Order #${data.order_id} placed` : data.error;
  load();
}
load();
