import Char "mo:core/Char";
import Text "mo:core/Text";
import VarArray "mo:core/VarArray";

import AsyncTester "../src";
import Base "base";

do {
  let mock = AsyncTester.CallTester<(), ()>(Base.DEBUG, "mock method", null);

  var x = ?();

  func g() : async () {
    mock.call_result(await* mock.call((), func() = x));
  };

  do {
    x := ?();
    let fut = Base.f(g);
    await* mock.wait(0, #called);
    mock.release(0);
    assert (await fut) == true;
  };

  do {
    x := null;
    let fut = Base.f(g);
    await* mock.wait(1, #called);
    mock.release(1);
    assert (await fut) == false;
  };

  mock.dispose();
};

do {
  var CHUNK_LENGTH = 3;
  var received = "";

  func receive(t : Text) : ?() {
    if (t == "") return null;
    received #= t;
    ?();
  };

  class Sender(receive : Text -> async ()) {
    let to_send = VarArray.repeat<Char>('0', 100);
    var start = 0;
    var end = 0;

    public func push(text : Text) {
      for (c in text.chars()) {
        to_send[end] := c;
        end += 1;
      };
    };

    public func send() : async () {
      var send = "";
      var i = 0;
      while (start < end and i < CHUNK_LENGTH) {
        send #= to_send[start].toText();
        i += 1;
        start += 1;
      };
      await receive(send);
    };
  };

  let mock = AsyncTester.CallTester<Text, ()>(Base.DEBUG, "receive", null);

  let sender = Sender(
    func(t : Text) : async () { mock.call_result(await* mock.call(t, receive)) }
  );

  sender.push("abc");
  let fut = sender.send();
  await* mock.wait(0, #called);
  assert received == "";
  mock.release(0);
  await fut;
  assert received == "abc";
};
