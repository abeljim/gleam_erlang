//// `process.call` builds its request in the calling process, so the function
//// that builds it may perform effects. Callbacks run in another process, such
//// as the one given to `process.spawn`, must be total.

import gleam/erlang/process
import gleam/list

pub effect Log {
  log(message: String) -> Nil
}

fn collect_logs(
  action: fn() -> a uses {Log, ..e},
) -> #(a, List(String)) uses e {
  let run = handle action() {
    log(message, resume) -> fn(logged) { resume(Nil)([message, ..logged]) }
    value -> fn(logged) { #(value, list.reverse(logged)) }
  }
  run([])
}

pub fn call_with_effectful_request_test() {
  let parent = process.new_subject()
  process.spawn(fn() {
    let requests = process.new_subject()
    process.send(parent, requests)
    let assert Ok(#(reply_to, number)) = process.receive(requests, 1000)
    process.send(reply_to, number * 2)
  })
  let assert Ok(requests) = process.receive(parent, 1000)

  assert collect_logs(fn() {
      process.call(requests, 1000, fn(reply_to) {
        log("building request")
        #(reply_to, 21)
      })
    })
    == #(42, ["building request"])
}
