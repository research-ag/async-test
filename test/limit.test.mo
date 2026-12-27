import AsyncTester "../src";
import Base "base";

// `wait` must not trap when the awaited state is already reached,
// even if the iteration limit is zero.
do {
  let mock = AsyncTester.SimpleStageTester<Nat>(Base.DEBUG, "zero limit", ?0);
  let id = mock.stage_unlocked(?7);
  assert mock.call_result(await* mock.call()) == 7;
  assert mock.state(id) == #responded;
  await* mock.wait(id, #called);
  await* mock.wait(id, #responded);
  mock.dispose();
};

// `run` must not trap when the response is released during the last
// allowed iteration (here: after exactly 3 rounds of waiting).
do {
  let mock = AsyncTester.ReleaseTester<Nat>(Base.DEBUG, "run limit", ?3);
  let fut = async mock.call_result(await* mock.call());
  var j = 3;
  while (j > 0) {
    await async ();
    j -= 1;
  };
  assert mock.state(0) == #called;
  mock.release(0, ?1);
  assert (await fut) == 1;
};
