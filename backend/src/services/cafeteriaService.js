const { v4: uuidv4 } = require('uuid');
const BaseRepository = require('../repositories/baseRepository');
const auditRepo = require('../repositories/auditRepository');
const { NotFoundError } = require('../utils/errors');

const cafeteriaRepo = new BaseRepository('cafeterias');

async function listCafeterias({ onlyActive = false } = {}) {
  const filters = onlyActive ? [['isActive', '==', true]] : [];
  return cafeteriaRepo.findAll(filters);
}

async function getCafeteriaById(id) {
  const doc = await cafeteriaRepo.findById(id);
  if (!doc) throw new NotFoundError('Cafeteria not found');
  return doc;
}

async function createCafeteria(data, actor) {
  const id = data.id || `CAF-${uuidv4().slice(0, 6).toUpperCase()}`;
  const created = await cafeteriaRepo.create(id, data);
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'CAFETERIA_CREATED',
    entityType: 'cafeterias',
    entityId: id,
    details: { name: created.name, officeLocation: created.officeLocation },
  });
  return created;
}

async function updateCafeteria(id, data, actor) {
  await getCafeteriaById(id);
  const updated = await cafeteriaRepo.update(id, data);
  await auditRepo.record({
    actorId: actor.id,
    actorName: actor.name,
    actorRole: actor.role,
    action: 'CAFETERIA_UPDATED',
    entityType: 'cafeterias',
    entityId: id,
    details: data,
  });
  return updated;
}

module.exports = {
  listCafeterias,
  getCafeteriaById,
  createCafeteria,
  updateCafeteria,
};
