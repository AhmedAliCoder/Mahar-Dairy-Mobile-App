export function requiredBidIncrement(currentBid) {
  if (!Number.isFinite(currentBid) || currentBid < 0) {
    throw new TypeError('currentBid must be a non-negative number.');
  }
  if (currentBid <= 50_000) return 2_000;
  if (currentBid <= 200_000) return 5_000;
  if (currentBid <= 500_000) return 10_000;
  return 20_000;
}

export function minimumNextBid(currentBid, hasBids = true) {
  if (!hasBids) return currentBid;
  return currentBid + requiredBidIncrement(currentBid);
}
