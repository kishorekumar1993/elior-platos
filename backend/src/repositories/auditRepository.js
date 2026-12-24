const { v4: uuidv4 } = require('uuid');
const BaseRepository = require('./baseRepository');

class AuditRepository extends BaseRepository {
  constructor() {
    super('audit_logs');
  }

  async record({ actorId, actorName, actorRole, action, entityType, entityId, details = {} }) {
    const id = `AUD-${uuidv4().slice(0, 8).toUpperCase()}`;
    return this.create(id, {
      actorId: actorId || 'SYSTEM',
      actorName: actorName || 'System',
      actorRole: actorRole || 'SYSTEM',
      action,
      entityType,
      entityId,
      details,
    });
  }
}

module.exports = new AuditRepository();
