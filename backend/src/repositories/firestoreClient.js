const fs = require('fs');
const path = require('path');
const { v4: uuidv4 } = require('uuid');
const env = require('../config/env');
const { isFirebaseActive, admin } = require('../config/firebase');

const DATA_DIR = path.resolve(process.cwd(), 'data');
const DATA_FILE = path.join(DATA_DIR, 'firestore-local.json');

function getNestedValue(obj, fieldPath) {
  return fieldPath.split('.').reduce((acc, part) => (acc && acc[part] !== undefined ? acc[part] : undefined), obj);
}

function matchesFilter(data, { field, op, value }) {
  const actual = getNestedValue(data, field);
  switch (op) {
    case '==':
      return actual === value;
    case '!=':
      return actual !== value;
    case 'in':
      return Array.isArray(value) && value.includes(actual);
    case 'array-contains':
      return Array.isArray(actual) && actual.includes(value);
    case '>':
      return actual > value;
    case '>=':
      return actual >= value;
    case '<':
      return actual < value;
    case '<=':
      return actual <= value;
    default:
      return false;
  }
}

function deepClone(obj) {
  return JSON.parse(JSON.stringify(obj));
}

class LocalDocSnapshot {
  constructor(id, data, ref) {
    this.id = id;
    this._data = data !== undefined && data !== null ? deepClone(data) : null;
    this.exists = this._data !== null;
    this.ref = ref;
  }

  data() {
    return this.exists ? deepClone(this._data) : undefined;
  }
}

class LocalQuerySnapshot {
  constructor(docs) {
    this.docs = docs;
    this.size = docs.length;
    this.empty = docs.length === 0;
  }
}

class LocalDocRef {
  constructor(store, collectionName, id) {
    this._store = store;
    this.collectionName = collectionName;
    this.id = id;
  }

  async get() {
    const col = this._store.getCollectionMap(this.collectionName);
    const data = col[this.id];
    return new LocalDocSnapshot(this.id, data, this);
  }

  async set(data, options = {}) {
    const col = this._store.getCollectionMap(this.collectionName);
    if (options.merge && col[this.id]) {
      col[this.id] = { ...col[this.id], ...deepClone(data) };
    } else {
      col[this.id] = deepClone(data);
    }
    this._store.persist();
  }

  async update(data) {
    const col = this._store.getCollectionMap(this.collectionName);
    if (!col[this.id]) {
      throw new Error(`Document ${this.collectionName}/${this.id} not found`);
    }
    col[this.id] = { ...col[this.id], ...deepClone(data) };
    this._store.persist();
  }

  async delete() {
    const col = this._store.getCollectionMap(this.collectionName);
    delete col[this.id];
    this._store.persist();
  }
}

class LocalQuery {
  constructor(store, collectionName, filters = [], orders = [], limitCount = null) {
    this._store = store;
    this.collectionName = collectionName;
    this._filters = filters;
    this._orders = orders;
    this._limitCount = limitCount;
  }

  where(field, op, value) {
    return new LocalQuery(
      this._store,
      this.collectionName,
      [...this._filters, { field, op, value }],
      this._orders,
      this._limitCount
    );
  }

  orderBy(field, direction = 'asc') {
    return new LocalQuery(
      this._store,
      this.collectionName,
      this._filters,
      [...this._orders, { field, direction }],
      this._limitCount
    );
  }

  limit(n) {
    return new LocalQuery(this._store, this.collectionName, this._filters, this._orders, n);
  }

  async get() {
    const col = this._store.getCollectionMap(this.collectionName);
    let entries = Object.entries(col)
      .map(([id, data]) => ({ id, data }))
      .filter(({ data }) => this._filters.every((f) => matchesFilter(data, f)));

    if (this._orders.length > 0) {
      entries.sort((a, b) => {
        for (const { field, direction } of this._orders) {
          const av = getNestedValue(a.data, field);
          const bv = getNestedValue(b.data, field);
          if (av === bv) continue;
          const cmp = av < bv ? -1 : 1;
          return direction === 'desc' ? -cmp : cmp;
        }
        return 0;
      });
    }

    if (this._limitCount !== null) {
      entries = entries.slice(0, this._limitCount);
    }

    const docs = entries.map(
      ({ id, data }) => new LocalDocSnapshot(id, data, new LocalDocRef(this._store, this.collectionName, id))
    );
    return new LocalQuerySnapshot(docs);
  }
}

class LocalCollectionRef extends LocalQuery {
  constructor(store, collectionName) {
    super(store, collectionName);
  }

  doc(id) {
    return new LocalDocRef(this._store, this.collectionName, id || uuidv4());
  }

  async add(data) {
    const ref = this.doc();
    await ref.set(data);
    return ref;
  }
}

class LocalFirestoreStore {
  constructor() {
    this.collections = {};
    this._txLock = Promise.resolve();
    this.loadFromDisk();
  }

  loadFromDisk() {
    if (env.nodeEnv === 'test') {
      this.collections = {};
      return;
    }
    try {
      if (fs.existsSync(DATA_FILE)) {
        this.collections = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'));
      }
    } catch {
      this.collections = {};
    }
  }

  persist() {
    if (env.nodeEnv === 'test') return;
    if (!fs.existsSync(DATA_DIR)) {
      fs.mkdirSync(DATA_DIR, { recursive: true });
    }
    fs.writeFileSync(DATA_FILE, JSON.stringify(this.collections, null, 2));
  }

  reset() {
    this.collections = {};
    this.persist();
  }

  getCollectionMap(name) {
    if (!this.collections[name]) {
      this.collections[name] = {};
    }
    return this.collections[name];
  }

  collection(name) {
    return new LocalCollectionRef(this, name);
  }

  runTransaction(fn) {
    const run = async () => {
      const snapshotBackup = deepClone(this.collections);
      const tx = {
        get: (refOrQuery) => refOrQuery.get(),
        set: (ref, data, opts) => {
          const col = this.getCollectionMap(ref.collectionName);
          if (opts && opts.merge && col[ref.id]) {
            col[ref.id] = { ...col[ref.id], ...deepClone(data) };
          } else {
            col[ref.id] = deepClone(data);
          }
        },
        update: (ref, data) => {
          const col = this.getCollectionMap(ref.collectionName);
          if (!col[ref.id]) {
            throw new Error(`Document ${ref.collectionName}/${ref.id} not found`);
          }
          col[ref.id] = { ...col[ref.id], ...deepClone(data) };
        },
        delete: (ref) => {
          const col = this.getCollectionMap(ref.collectionName);
          delete col[ref.id];
        },
      };
      try {
        const result = await fn(tx);
        this.persist();
        return result;
      } catch (err) {
        this.collections = snapshotBackup;
        throw err;
      }
    };

    const next = this._txLock.then(run, run);
    this._txLock = next.catch(() => {});
    return next;
  }
}

const localStore = new LocalFirestoreStore();

function getDb() {
  if (isFirebaseActive()) {
    return admin.firestore();
  }
  return localStore;
}

module.exports = {
  getDb,
  localStore,
};
