import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter } from 'k6/metrics';

const gatewayErrors = new Counter('gateway_502_503_504');
export const options = {
  stages: [
    { duration: '30s', target: 30 },
    { duration: '2m', target: 30 },
    { duration: '30s', target: 0 },
  ],
  thresholds: {
    gateway_502_503_504: ['count==0'],
    http_req_failed: ['rate==0'],
  },
};

export default function () {
  const res = http.post('http://127.0.0.1:8088/api/v1/orders', JSON.stringify({
    buyerId: `lab4-${__VU}-${__ITER}`, amountCents: 1000,
  }), { headers: { Host: 'api.local', 'Content-Type': 'application/json' }, timeout: '10s' });
  if ([502, 503, 504].includes(res.status)) gatewayErrors.add(1);
  if (res.status !== 201) console.error(`HTTP ${res.status} at ${new Date().toISOString()}, transport=${res.error || "none"}, code=${res.error_code || "none"}: ${String(res.body).slice(0, 200)}`);
  check(res, { 'order created (201)': r => r.status === 201 });
  sleep(1);
}
