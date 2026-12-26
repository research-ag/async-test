[![mops](https://oknww-riaaa-aaaam-qaf6a-cai.raw.ic0.app/badge/mops/async-test)](https://mops.one/async-test)
[![documentation](https://oknww-riaaa-aaaam-qaf6a-cai.raw.ic0.app/badge/documentation/async-test)](https://mops.one/async-test/docs)

# Asynchronous methods tester for Motoko

## Overview

Often code under test (CUT) depends on external asynchronous methods. We provide functionality to mock those methods i.e. manage their responses and response times.

### Links

The package is published on [MOPS](https://mops.one/async-test) and [GitHub](https://github.com/research-ag/async-test).

The API documentation can be found [here](https://mops.one/async-test/docs).

For updates, help, questions, feedback and other requests related to this package join us on:

- [OpenChat group](https://oc.app/2zyqk-iqaaa-aaaar-anmra-cai)
- [Twitter](https://twitter.com/mr_research_ag)
- [Dfinity forum](https://forum.dfinity.org/)

### Motivation

Consider such a code to test:

This is the API of a target canister which is being called by the canister that we are testing.

```motoko
type TargetAPI = {
  amount : shared () -> async Nat;
};

```

This is the original code to test that make asynchronous calls.
It is a class that is wrapped in a shim layer of an actor.
For convenience we test the class, not the actor.

With this technique the class functions are usually async\*.

We assume that the dependency on the call target is injected via a constructor argument.
This should be standard practice because it is the most flexible for testing.
This technique is used instead of, for example, passing in the actor type or
passing in the principal of the target actor.

We can mock the target (see further below) but we cannot modify the code in this class.
This code is usually given to us and imported.

```motoko
class CodeToTest(targetAPI : TargetAPI) {
  public var balance : Int = 0;

  public func fetch() : async* Int {
    await async ();
    let delta = await targetAPI.amount();
    balance += delta;
    balance;
  };
};

```

Let's solve the following problem by a simple tester:

```motoko
class ExampleTester<T>(default : T) {
  var lock_ = false;

  var x : T = default;

  public func lock() = if (lock_) Runtime.trap("") else lock_ := true;

  public func release() = if (not lock_) Runtime.trap("") else lock_ := false;

  public func await_unlock() : async* () { while (lock_) await async () };

  public func get() : T = if (lock_) Runtime.trap("") else x;

  public func set(value : T) = x := value;
};

```

Testing code:

```motoko
let target = object {
  public let amount_ = ExampleTester<Nat>(0);

  public shared func amount() : async Nat {
    await* amount_.await_unlock();
    amount_.get();
  };
};

let code = CodeToTest(target);

target.amount_.set(5);
target.amount_.lock();

let fut0 = async await* code.fetch();
await async ();
target.amount_.release();
let r0 = await fut0;

assert r0 == 5;

```

The classes provided in this library are spin-offs of the ExampleTester.

### Interface

| Class               | The response is defined                                     | Calls                                      |
| ------------------- | ----------------------------------------------------------- | ------------------------------------------ |
| `SimpleStageTester` | before the call, as a value                                 | must be staged, are answered in that order |
| `StageTester`       | before the call, by functions that can use the argument     | must be staged, are answered in that order |
| `CallTester`        | when the mock makes the call, by a function of the argument | any number                                 |
| `ReleaseTester`     | when the test releases the response, as a value             | any number                                 |

The mocked method calls `call`, which returns the index of the response, and then `call_result` with this index. The test controls the responses by their index:

- `stage` prepares a locked response, `stage_unlocked` one that does not have to be released (only `SimpleStageTester` and `StageTester`).
- `wait` waits until a response is `#called` or `#responded`. After `#responded` the code under test may need more rounds to process the response. Await its future to be sure.
- `release` lets a locked response return.
- `state` returns the state of a response.
- `dispose` traps if there are responses that were not used or not released. Call it at the end of a test.

A response of `null` stands for a reject. The mocked method then throws an error with the code `#canister_reject`.

The constructor arguments are a flag for debug output, a name that appears in error messages, and the maximum number of rounds to wait (`null` for the default of 100).

## Usage

### Install with mops

You need `mops` installed. In your project directory run:

```
mops add --dev async-test
```

In the Motoko source file import the package as:

```
import AsyncTester "mo:async-test";
```

### Example

```motoko
import AsyncTester "mo:async-test";

let amount_ = AsyncTester.SimpleStageTester<Nat>(false, "amount", null);

let target = object {
  public shared func amount() : async Nat {
    amount_.call_result(await* amount_.call());
  };
};

let i = amount_.stage(?5);
let future = target.amount();
await* amount_.wait(i, #called);
// the call is underway, the test can do something else here
amount_.release(i);
assert (await future) == 5;
amount_.dispose();

```

More examples are in the [tests](test).

### Build & test

We need up-to-date versions of `node`, `moc` and `mops` installed.

Then run:

```
git clone git@github.com:research-ag/async-test.git
mops install
mops test
```

### Formatting

To format the code, run:

```
npm install --no-save prettier prettier-plugin-motoko
npx prettier --plugin prettier-plugin-motoko --write '**/*.{mo,json,md}'
```

## Copyright

MR Research AG, 2024-2025

## Authors

Main author: Timo Hanke (timohanke), Andrii Stepanov (AStepanov25)

Contributors: Timo Hanke (timohanke), Andrii Stepanov (AStepanov25)

## License

Apache-2.0
