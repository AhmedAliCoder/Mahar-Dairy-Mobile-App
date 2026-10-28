export function httpError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

export function asyncRoute(handler) {
  return (request, response, next) => {
    Promise.resolve(handler(request, response, next)).catch(next);
  };
}

export const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function isUuid(value) {
  return typeof value === 'string' && uuidPattern.test(value);
}

export function string(value) {
  return typeof value === 'string' ? value.trim() : '';
}

export function parseLimitOffset(query, { defaultLimit = 20, maxLimit = 100 } = {}) {
  const limit = Math.min(
    Math.max(Number.parseInt(query?.limit, 10) || defaultLimit, 1),
    maxLimit,
  );
  const offset = Math.max(Number.parseInt(query?.offset, 10) || 0, 0);
  return { limit, offset };
}
