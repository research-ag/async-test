import Error "mo:core/Error";
import Runtime "mo:core/Runtime";
import Text "mo:core/Text";

import AsyncTester "../src";

// Traps can only be tested on a replica: the interpreter stops at the first one. Each case runs in
// its own message, so that its trap does not stop the test. If that message has a call underway
// then the trap must be in a further message, otherwise its text is lost.
actor {
  type Case = {
    #notStaged;
    #notStagedNoName;
    #noResultYet;
    #noResultRejected;
    #wrongState;
    #wrongRelease;
    #wrongCallResult;
    #releasedTwice;
    #releasedUnlocked;
    #runLimit;
    #waitLimit;
    #disposeNotUsed;
    #disposeNotReleased;
    #disposeCallTester;
    #disposeReleaseTester;
    #rejected;
    #rejectedNoName;
  };

  public func run(c : Case) : async () {
    let name = switch c {
      case (#notStagedNoName or #rejectedNoName) "";
      case _ "m";
    };
    let stage = AsyncTester.SimpleStageTester<Nat>(false, name, ?3);
    let call = AsyncTester.CallTester<(), Nat>(false, name, ?3);
    let release = AsyncTester.ReleaseTester<Nat>(false, name, ?3);
    ignore stage.stage_unlocked(?0);
    ignore await* stage.call(); // so that the index below is 1

    switch c {
      case (#notStaged or #notStagedNoName) ignore await* stage.call();
      case (#noResultYet) ignore stage.call_result(stage.stage(?1));
      case (#noResultRejected) {
        let i = stage.stage_unlocked(null);
        try ignore await* stage.call() catch _ {};
        ignore stage.call_result(i);
      };
      case (#wrongState) ignore stage.state(1);
      case (#wrongRelease) stage.release(1);
      case (#wrongCallResult) ignore stage.call_result(1);
      case (#releasedTwice) {
        let i = stage.stage(?1);
        stage.release(i);
        stage.release(i);
      };
      case (#releasedUnlocked) stage.release(stage.stage_unlocked(?1));
      case (#runLimit) {
        ignore stage.stage(?1);
        ignore await* stage.call();
      };
      case (#waitLimit) await* stage.wait(stage.stage(?1), #called);
      case (#disposeNotUsed) {
        ignore stage.stage_unlocked(?1);
        stage.dispose();
      };
      case (#disposeNotReleased) {
        ignore stage.stage(?1);
        ignore async { ignore await* stage.call() };
        await* stage.wait(1, #called);
        await async { stage.dispose() };
      };
      case (#disposeCallTester) {
        ignore async { ignore await* call.call((), func() = ?1) };
        await* call.wait(0, #called);
        await async { call.dispose() };
      };
      case (#disposeReleaseTester) {
        ignore async { ignore await* release.call() };
        await* release.wait(0, #called);
        await async { release.dispose() };
      };
      case (#rejected or #rejectedNoName) {
        ignore stage.stage_unlocked(null);
        ignore await* stage.call();
      };
    };
  };

  public func runTests() : async () {
    let cases : [(Case, Text)] = [
      (#notStaged, "Call without a staged response. Method name: m. Index: 1."),
      (#notStagedNoName, "Call without a staged response. Index: 1."),
      (#noResultYet, "No call result, there was no response yet. Method name: m. Index: 1."),
      (#noResultRejected, "No call result, the response was rejected. Method name: m. Index: 1."),
      (#wrongState, "There is no response with this index. Method name: m. Index: 1."),
      (#wrongRelease, "There is no response with this index. Method name: m. Index: 1."),
      (#wrongCallResult, "There is no response with this index. Method name: m. Index: 1."),
      (#releasedTwice, "Response is not locked: it was released before or staged unlocked. "
      # "Method name: m. Index: 1."),
      (#releasedUnlocked, "Response is not locked: it was released before or staged unlocked. "
      # "Method name: m. Index: 1."),
      (#runLimit, "Iteration limit reached in run. Method name: m. Index: 1."),
      (#waitLimit, "Iteration limit reached in wait. Method name: m. Index: 1."),
      (#disposeNotUsed, "Some responses are not used. Method name: m. Index: 1."),
      (#disposeNotReleased, "Some responses are not released. Method name: m. Index: 1."),
      (#disposeCallTester, "Some responses are not released. Method name: m. Index: 0."),
      (#disposeReleaseTester, "Some responses are not released. Method name: m. Index: 0."),
      (#rejected, "Response rejected. Method name: m. Index: 1."),
      (#rejectedNoName, "Response rejected. Index: 1."),
    ];
    for ((c, expected) in cases.values()) {
      let message = try {
        await run(c);
        "no error";
      } catch e e.message();
      if (not message.contains(#text expected)) {
        Runtime.trap(debug_show c # ": expected \"" # expected # "\", but got \"" # message # "\"");
      };
    };
  };
};
