const { getDb } = require('./firestoreClient');

class BaseRepository {
  constructor(collectionName) {
    this.collectionName = collectionName;
  }

  col() {
    return getDb().collection(this.collectionName);
  }

  async findById(id) {
    const snap = await this.col().doc(id).get();
    return snap.exists ? { id: snap.id, ...snap.data() } : null;
  }

  async findAll(filters = []) {
    let query = this.col();
    for (const [field, op, value] of filters) {
      query = query.where(field, op, value);
    }
    const snap = await query.get();
    return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
  }

  async create(id, data) {
    const now = new Date().toISOString();
    const doc = {
      ...data,
      id,
      createdAt: data.createdAt || now,
      updatedAt: now,
    };
    await this.col().doc(id).set(doc);
    return doc;
  }

  async update(id, data) {
    const now = new Date().toISOString();
    const payload = { ...data, updatedAt: now };
    await this.col().doc(id).update(payload);
    return this.findById(id);
  }

  async remove(id) {
    await this.col().doc(id).delete();
    return { id, deleted: true };
  }
}

module.exports = BaseRepository;
