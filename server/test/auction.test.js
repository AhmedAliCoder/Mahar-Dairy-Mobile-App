import assert from 'node:assert/strict';
import { test } from 'node:test';
import { minimumNextBid, requiredBidIncrement } from '../src/auction.js';

test('auction increments follow every required PKR price boundary', () => {
  const cases = [
    [0, 2_000],
    [49_999, 2_000],
    [50_000, 2_000],
    [50_001, 5_000],
    [150_000, 5_000],
    [200_000, 5_000],
    [200_001, 10_000],
    [450_000, 10_000],
    [500_000, 10_000],
    [500_001, 20_000],
    [1_000_000, 20_000],
  ];
  for (const [currentBid, increment] of cases) {
    assert.equal(requiredBidIncrement(currentBid), increment);
  }
});

test('minimum next bid adds the automatic increment except for first bids', () => {
  assert.equal(minimumNextBid(30_000), 32_000);
  assert.equal(minimumNextBid(50_000), 52_000);
  assert.equal(minimumNextBid(150_000), 155_000);
  assert.equal(minimumNextBid(200_000), 205_000);
  assert.equal(minimumNextBid(450_000), 460_000);
  assert.equal(minimumNextBid(500_000), 510_000);
  assert.equal(minimumNextBid(30_000, false), 30_000);
});

test('auction increment rejects invalid current prices', () => {
  assert.throws(() => requiredBidIncrement(-1), /non-negative/);
  assert.throws(() => requiredBidIncrement(Number.NaN), /non-negative/);
});
