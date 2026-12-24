import React from 'react';

const STATUS_MAP = {
  NEW: 'badge-info',
  ACCEPTED: 'badge-info',
  PREPARING: 'badge-warning',
  'READY FOR PICKUP': 'badge-success',
  COMPLETED: 'badge-success',
  SUCCESS: 'badge-success',
  APPROVED: 'badge-success',
  ACTIVE: 'badge-success',
  REJECTED: 'badge-danger',
  CANCELLED: 'badge-danger',
  FAILED: 'badge-danger',
  FAILURE: 'badge-danger',
  INACTIVE: 'badge-neutral',
  PENDING: 'badge-warning',
  PAYMENT_PENDING: 'badge-warning',
  REFUNDED: 'badge-neutral',
};

export default function StatusBadge({ value }) {
  const cls = STATUS_MAP[String(value || '').toUpperCase()] || 'badge-neutral';
  return <span className={`badge ${cls}`}>{value}</span>;
}
