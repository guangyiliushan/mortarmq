///|
/// In-memory placeholder state for the single-machine walking skeleton,
/// plus a tiny file nudge for the restart case. It is not a store, ledger,
/// auth or metrics.
struct LoopState {
  mut visible_tail : UInt64
  mut acked : UInt64
  mut publish_ok : UInt64
  mut ack_ok : UInt64
  mut claim_count : UInt64
  visible_path : String
  acked_path : String
  metrics_path : String
  claim_path : String
  last_key_path : String
  last_value_path : String
  data_path : String
  group_ledger_path : String
  commit0_path : String
  commit1_path : String
  mut witness_generation : UInt64
  mut witness_slot : Byte
  mut ledger : @group.AckLedger
  mut token_data : Bytes
  fault_early_pub_ok : Bool
  mut credit : @flow_control.CreditWindow
  mut topic_declared : Bool
  mut subscription_authorized : Bool
  mut role_code : UInt
  mut msg_topic : UInt
  mut msg_incarnation : Bytes
  mut msg_partition : UInt
  mut msg_group : Bytes
  mut msg_member : UInt
  mut pending_seq : UInt64
  mut pending_delivery : UInt64
  mut pending_bytes : UInt64
  mut pending_sub : UInt
  mut pending_topic : UInt
  mut pending_incarnation : Bytes
  mut pending_partition : UInt
  mut pending_group : Bytes
  mut pending_member : UInt
  mut pending_membership : UInt
  mut pending_assignment : UInt
  mut pending_ownership : UInt
  mut credit_next_grant : UInt
  mut credit_has_last : Bool
  mut credit_last_grant : UInt
  mut credit_last_mode : UInt
  mut credit_last_count : UInt
  mut credit_last_bytes : UInt
  mut last_ack_seq : UInt64
  mut last_ack_delivery : UInt64
  mut fault_key : Bytes
  mut fault_value : Bytes
}

///|
async fn read_flag(path : String) -> Bool {
  if @fs.exists(path) {
    @fs.read_file(path).text() == "1"
  } else {
    false
  }
}

///|
/// One loopback connection may carry several frames now: after each reply the
/// same socket is read again for the next 10-byte header.
async fn serve_session(tcp : @socket.Tcp, state : LoopState) -> Unit {
  let mut has_connected = false
  state.role_code = 0U
  state.subscription_authorized = false
  state.credit = @flow_control.CreditWindow::new(0U, 0U)
  while true {
    let head = @io.Reader::read_exactly(tcp, 10) catch { _ => b"" }
    if head.length() < 10 { break }
    let n = (head[0].to_uint() << 24) + (head[1].to_uint() << 16) + (head[2].to_uint() << 8) + head[3].to_uint()
    if n < 8U || n > 16777216U {
      @io.Writer::write(tcp, "BAD-FRAME\n") catch { _ => () }
      break
    }
    let rest = @io.Reader::read_exactly(tcp, n.reinterpret_as_int() - 6) catch { _ => b"" }
    let full = Bytes::makei(10 + rest.length(), i => if i < 10 { head[i] } else { rest[i - 10] })
    let mut connect_ok = true
    if head[4] == b'\x01' {
      connect_ok = match @protocol.decode_frame(full[:]) {
        @protocol.Full(v) => match @protocol.parse_connect(v.body) {
          @protocol.Connect(r) => {
            let rc = @auth.role_code(state.token_data, r.token, r.tenant, r.ns)
            if rc != 0U { state.role_code = rc }
            rc != 0U
          }
          _ => false
        }
        _ => false
      }
    }
    let mut pub_ok = true
    let mut pub_key : BytesView = b""[:]
    let mut pub_value : BytesView = b""[:]
    let mut pub_headers : BytesView = b""[:]
    if head[4] == b'\x03' {
      pub_ok = match @protocol.decode_frame(full[:]) {
        @protocol.Full(v) => match @protocol.parse_pub(v.body) {
          @protocol.Pub(r) => { pub_key = r.key; pub_value = r.value; pub_headers = r.headers_raw; if has_connected && state.role_code == 2U { state.msg_topic = r.topic; state.msg_incarnation = r.incarnation.to_owned(); state.msg_partition = r.partition }; true }
          _ => false
        }
        _ => false
      }
    }
    let mut pull_ok = true
    let mut pull_max_bytes : UInt = 0U
    let mut pull_sub : UInt = 0U
    let mut pull_group : Bytes = b""
    if head[4] == b'\x0B' {
      pull_ok = match @protocol.decode_frame(full[:]) {
        @protocol.Full(v) => match @protocol.parse_pull(v.body) {
          @protocol.Pull(r) => { pull_max_bytes = r.max_bytes; pull_sub = r.subscription; pull_group = r.group_instance.to_owned(); r.max_count > 0U && r.max_bytes > 0U }
          _ => false
        }
        _ => false
      }
    }
    let mut declare_ok = true
    if head[4] == b'\x02' {
      declare_ok = match @protocol.decode_frame(full[:]) {
        @protocol.Full(v) => match @protocol.parse_declare(v.body) {
          @protocol.Declare(r) => if has_connected && r.action == 1U { state.topic_declared = true; true } else { false }
          _ => false
        }
        _ => false
      }
    }
    let mut sub_ok = true
    if head[4] == b'\x04' {
      sub_ok = match @protocol.decode_frame(full[:]) {
        @protocol.Full(v) => match @protocol.parse_sub(v.body) {
          @protocol.Sub(r) => {
            if has_connected && state.topic_declared && state.role_code != 0U && r.credit_count > 0U && r.credit_bytes > 0U {
              state.subscription_authorized = true
              state.credit = @flow_control.CreditWindow::new(r.credit_count, r.credit_bytes)
              state.msg_topic = r.topic
              state.msg_incarnation = r.incarnation.to_owned()
              state.msg_group = @store_native.sha256(r.group[:])[:16].to_owned()
              state.msg_member = r.member_id
              true
            } else { false }
          }
          _ => false
        }
        _ => false
      }
    }
    let mut ack_ok = true
    let mut ack_seq : UInt64 = 0UL
    let mut ack_delivery : UInt64 = 0UL
    let mut ack_sub : UInt = 0U
    let mut ack_topic : UInt64 = 0UL
    let mut ack_incarnation : Bytes = b""
    let mut ack_partition : UInt = 0U
    let mut ack_group : Bytes = b""
    let mut ack_member : UInt64 = 0UL
    let mut ack_membership : UInt64 = 0UL
    let mut ack_assignment : UInt64 = 0UL
    let mut ack_ownership : UInt64 = 0UL
    if head[4] == b'\x05' {
      ack_ok = match @protocol.decode_frame(full[:]) {
        @protocol.Full(v) => match @protocol.parse_ack(v.body) {
          @protocol.Ack(r) => {
            if r.item_count > 0U {
              ack_seq = r.items[0].seq
              ack_delivery = r.items[0].delivery_id
            }
            ack_sub = r.subscription
            ack_topic = r.topic
            ack_incarnation = r.incarnation.to_owned()
            ack_partition = r.partition
            ack_group = r.group_instance.to_owned()
            ack_member = r.member_id
            ack_membership = r.membership
            ack_assignment = r.assignment
            ack_ownership = r.ownership
            r.mode == 0U && r.flags == 0U && r.item_count == 1U
          }
          _ => false
        }
        _ => false
      }
    }
    let mut credit_ok = true
    if head[4] == b'\x0F' {
      credit_ok = match @protocol.decode_frame(full[:]) {
        @protocol.Full(v) => match @protocol.parse_credit(v.body) {
          @protocol.Credit(r) => {
            if has_connected && state.subscription_authorized && r.subscription == 1U && r.membership == state.msg_member && r.assignment == 1U && r.credit_epoch == 1U {
              if state.credit_has_last && r.grant_seq == state.credit_last_grant && r.mode == state.credit_last_mode && r.count == state.credit_last_count && r.bytes == state.credit_last_bytes {
                true
              } else if r.grant_seq == state.credit_next_grant {
                let applied = if r.mode == 1U { state.credit.credit_add(r.count, r.bytes) } else { state.credit.credit_set(r.count, r.bytes) }
                if applied {
                  state.credit_has_last = true
                  state.credit_last_grant = r.grant_seq
                  state.credit_last_mode = r.mode
                  state.credit_last_count = r.count
                  state.credit_last_bytes = r.bytes
                  state.credit_next_grant = r.grant_seq + 1U
                  true
                } else { false }
              } else { false }
            } else { false }
          }
          _ => false
        }
        _ => false
      }
    }
    let mut pull_deliver = false
    let mut pull_sent : UInt = 0U
    let mut pull_sent_bytes : UInt = 0U
    let mut msg_frame : Bytes = b""
    if head[4] == b'\x01' && connect_ok {
      has_connected = true
      state.subscription_authorized = false
      state.credit = @flow_control.CreditWindow::new(0U, 0U)
    }
    if head[4] == b'\x03' && pub_ok && has_connected && state.role_code == 2U {
      if state.fault_early_pub_ok {
        state.visible_tail = state.visible_tail + 1UL
        state.publish_ok = state.publish_ok + 1UL
        state.fault_key = Bytes::makei(pub_key.length(), i => pub_key[i])
        state.fault_value = Bytes::makei(pub_value.length(), i => pub_value[i])
        @fs.write_file(state.metrics_path, @telemetry.render_e2(state.publish_ok, state.ack_ok, state.visible_tail, state.visible_tail - state.acked, state.visible_tail - state.acked), sync=Full)
      } else {
      let new_tail = state.visible_tail + 1UL
      let message_id = Bytes::makei(16, i => if i < 8 { b'\x00' } else { (new_tail >> ((15 - i) * 8)).to_uint().to_byte() })
      let record : @store_native.RecordDraft = {
        message_id,
        visible_time: 1UL,
        append_time: 1UL,
        producer_seq: new_tail,
        key: Bytes::makei(pub_key.length(), i => pub_key[i]),
        headers: Bytes::makei(pub_headers.length(), i => pub_headers[i]),
        value: Bytes::makei(pub_value.length(), i => pub_value[i]),
      }
      let meta : @store_native.BatchMeta = {
        base_offset: state.visible_tail,
        producer_epoch: 1U,
        first_timestamp: 1UL,
        max_timestamp: 1UL,
        producer_id: 7UL,
        first_sequence: 1UL,
        leader_epoch: 1UL,
      }
      @fs.write_file(state.data_path, @store_native.encode_batch(meta, [record]), create_mode=OpenOrCreate, append=true, sync=Full)
      let new_end = @fs.read_file(state.data_path).binary().length().to_uint64()
      let next_slot : Byte = if state.witness_slot == b'\x00' { b'\x01' } else { b'\x00' }
      let witness : @store_native.CommitWitness = {
        slot: next_slot,
        generation: state.witness_generation + 1UL,
        log_id: Bytes::makei(32, _ => b'\x00'),
        commit_end: new_tail + 1UL,
        applied_end: state.visible_tail + 1UL,
        visible_tail: state.visible_tail,
        segment_generation: 0UL,
        end_byte: new_end,
        prefix_hash: @store_native.sha256(@fs.read_file(state.data_path).binary()[:]),
      }
      let cpath = if next_slot == b'\x00' { state.commit0_path } else { state.commit1_path }
      @fs.write_file(cpath, @store_native.encode_witness(witness), sync=Full)
      state.witness_generation = state.witness_generation + 1UL
      state.witness_slot = next_slot
      state.visible_tail = new_tail
      state.publish_ok = state.publish_ok + 1UL
      @fs.write_file(state.visible_path, "1", sync=Full)
      @fs.write_file(state.metrics_path, @telemetry.render_e2(state.publish_ok, state.ack_ok, state.visible_tail, state.visible_tail - state.acked, state.visible_tail - state.acked), sync=Full)
      @fs.write_file(state.last_key_path, Bytes::makei(pub_key.length(), i => pub_key[i]), sync=Full)
      @fs.write_file(state.last_value_path, Bytes::makei(pub_value.length(), i => pub_value[i]), sync=Full)
      }
    } else if head[4] == b'\x0B' && pull_ok && pull_sub == 1U && pull_group == state.msg_group && has_connected && state.pending_seq == 0UL && state.visible_tail > state.acked && state.subscription_authorized && state.credit.free_count() > 0U {
      let seq = state.ledger.next_seq()
      let mut rec_mid : Bytes = b""
      let mut rec_key : Bytes = b""
      let mut rec_headers : Bytes = b""
      let mut rec_value : Bytes = b""
      if @fs.exists(state.data_path) {
        match @store_native.decode_batches(@fs.read_file(state.data_path).binary()[:]) {
          @store_native.Batches(bs) => {
            let mut ni = 0UL
            for b in bs {
              for rr in b.records {
                if ni == seq - 1UL {
                  rec_mid = rr.message_id
                  rec_key = rr.key
                  rec_headers = rr.headers
                  rec_value = rr.value
                }
                ni = ni + 1UL
              }
            }
          }
          _ => ()
        }
      }
      if state.fault_early_pub_ok && rec_value.length() == 0 && rec_key.length() == 0 {
        rec_key = state.fault_key
        rec_value = state.fault_value
        rec_mid = Bytes::makei(16, i => if i == 15 { seq.to_uint().to_byte() } else { b'\x00' })
      }
      let rid = (full[6].to_uint() << 24) | (full[7].to_uint() << 16) | (full[8].to_uint() << 8) | full[9].to_uint()
      let delivery_now = seq + state.claim_count
      let msgf : @protocol.MsgFields = {
        request_id: rid,
        subscription: 1U,
        topic: state.msg_topic,
        incarnation: state.msg_incarnation,
        partition: state.msg_partition,
        group_instance: state.msg_group,
        member_id: state.msg_member,
        membership: 1U,
        assignment: 1U,
        ownership: 1U,
        seq,
        delivery_id: delivery_now,
        attempt: (state.claim_count + 1UL).to_uint(),
        message_id: rec_mid,
        key: rec_key,
        headers: rec_headers,
        value: rec_value,
      }
      let frame = @protocol.encode_msg_frame(msgf)
      let need_bytes = frame.length().reinterpret_as_uint()
      let was_claimed = state.ledger.is_claimed(seq)
      if need_bytes <= pull_max_bytes && state.credit.reserve(1U, need_bytes) && (was_claimed || state.ledger.claim(seq)) {
        pull_deliver = true
        pull_sent = 1U
        pull_sent_bytes = need_bytes
        msg_frame = frame
        state.pending_seq = seq
        state.pending_delivery = delivery_now
        state.pending_bytes = need_bytes.to_uint64()
        state.pending_sub = 1U
        state.pending_topic = state.msg_topic
        state.pending_incarnation = state.msg_incarnation
        state.pending_partition = state.msg_partition
        state.pending_group = state.msg_group
        state.pending_member = state.msg_member
        state.pending_membership = 1U
        state.pending_assignment = 1U
        state.pending_ownership = 1U
        state.claim_count = state.claim_count + 1UL
        @fs.write_file(state.claim_path, state.claim_count.to_string(), sync=Full)
        @fs.write_file(state.group_ledger_path, @group.encode_ledger_snapshot(state.ledger), sync=Full)
      }
    } else if head[4] == b'\x05' && ack_ok && has_connected {
      if state.last_ack_seq != 0UL && ack_seq == state.last_ack_seq && ack_delivery == state.last_ack_delivery {
        ack_ok = true
      } else if !state.subscription_authorized {
        ack_ok = false
      } else if state.pending_seq == 0UL || ack_seq != state.pending_seq || ack_delivery != state.pending_delivery || ack_sub != state.pending_sub || ack_topic != state.pending_topic.to_uint64() || ack_incarnation != state.pending_incarnation || ack_partition != state.pending_partition || ack_group != state.pending_group || ack_member != state.pending_member.to_uint64() || ack_membership != state.pending_membership.to_uint64() || ack_assignment != state.pending_assignment.to_uint64() || ack_ownership != state.pending_ownership.to_uint64() {
        ack_ok = false
      } else if state.ledger.ack(ack_seq) {
        ignore(state.credit.settle(1U, state.pending_bytes.to_uint()))
        state.acked = state.ledger.ack_floor()
        state.ack_ok = state.ack_ok + 1UL
        state.last_ack_seq = ack_seq
        state.last_ack_delivery = ack_delivery
        state.pending_seq = 0UL
        state.pending_delivery = 0UL
        state.pending_bytes = 0UL
        @fs.write_file(state.acked_path, state.acked.to_string(), sync=Full)
        @fs.write_file(state.metrics_path, @telemetry.render_e2(state.publish_ok, state.ack_ok, state.visible_tail, state.visible_tail - state.acked, state.visible_tail - state.acked), sync=Full)
        @fs.write_file(state.group_ledger_path, @group.encode_ledger_snapshot(state.ledger), sync=Full)
      } else {
        ack_ok = false
      }
    }
    let reply = if head[4] == b'\x01' { if connect_ok { "CONNECT-OK\n" } else { "CONNECT-BAD\n" } } else if !has_connected { "AUTH-REQUIRED\n" } else if head[4] == b'\x03' { if !pub_ok { "PUB-BAD\n" } else if state.role_code != 2U { "PUB-DENIED\n" } else { "PUB-OK\n" } } else if head[4] == b'\x0B' { if !pull_ok { "PULL-BAD\n" } else if pull_deliver { "MSG\n" } else { "EMPTY\n" } } else if head[4] == b'\x02' { if declare_ok { "DECLARE-OK\n" } else { "DECLARE-BAD\n" } } else if head[4] == b'\x04' { if sub_ok { "SUB-OK\n" } else { "SUB-BAD\n" } } else if head[4] == b'\x05' { if ack_ok { "ACK-OK\n" } else { "ACK-BAD\n" } } else if head[4] == b'\x0F' { if credit_ok { "CREDIT-OK\n" } else { "CREDIT-BAD\n" } } else if head[4] == b'\x07' { "PING-OK\n" } else { "BAD-FRAME\n" }
    if pull_deliver {
      @io.Writer::write(tcp, msg_frame) catch { _ => () }
      let rid_end = (full[6].to_uint() << 24) | (full[7].to_uint() << 16) | (full[8].to_uint() << 8) | full[9].to_uint()
      @io.Writer::write(tcp, encode_pull_end(rid_end, pull_sent, pull_sent_bytes)) catch { _ => () }
    } else {
      @io.Writer::write(tcp, reply) catch { _ => () }
    }
    if head[4] == b'\x01' && !connect_ok { break }
  }
  tcp.close()
}


///|
async fn admin_loop(server : @socket.TcpServer) -> Unit {
  while true {
    let (tcp, _) = server.accept()
    let buf = FixedArray::make(1024, b'\x00')
    ignore(@io.Reader::read(tcp, buf, offset=0, max_len=1024) catch { _ => 0 })
    @io.Writer::write(tcp, "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK") catch { _ => () }
    tcp.close()
  }
}
///|
fn main {
  @async.run_async_main(async fn() {
    let args = @env.args()
    let addr = if args.length() > 1 { args[1] } else { "127.0.0.1:18080" }
    let dir = if args.length() > 2 { args[2] } else { "single-machine-state" }
    let fault_early = args.length() > 4 && args[4] == "early-pub-ok"
    let admin_addr = if args.length() > 5 { args[5] } else { "" }
    let admin_only = args.length() > 6 && args[6] == "admin-only"
    ignore(@fs.mkdir(dir, recursive=true, allow_exist=true))
    let state = LoopState::{ visible_tail: 0UL, acked: 0UL, publish_ok: 0UL, ack_ok: 0UL, claim_count: 0UL,
      visible_path: dir + "/visible.txt", acked_path: dir + "/acked.txt", metrics_path: dir + "/metrics.txt", claim_path: dir + "/claim.txt",
      last_key_path: dir + "/last_key.bin", last_value_path: dir + "/last_value.bin", data_path: dir + "/data.bin", group_ledger_path: dir + "/group_ledger.bin",
      commit0_path: dir + "/commit.0", commit1_path: dir + "/commit.1", witness_generation: 0UL, witness_slot: b'\x00', ledger: @group.AckLedger::new(1UL), token_data: b"", fault_early_pub_ok: fault_early, credit: @flow_control.CreditWindow::new(0U, 0U), topic_declared: false, subscription_authorized: false, role_code: 0U, msg_topic: 0U, msg_incarnation: b"", msg_partition: 0U, msg_group: b"", msg_member: 0U, pending_seq: 0UL, pending_delivery: 0UL, pending_bytes: 0UL, pending_sub: 0U, pending_topic: 0U, pending_incarnation: b"", pending_partition: 0U, pending_group: b"", pending_member: 0U, pending_membership: 0U, pending_assignment: 0U, pending_ownership: 0U, credit_next_grant: 1U, credit_has_last: false, credit_last_grant: 0U, credit_last_mode: 0U, credit_last_count: 0U, credit_last_bytes: 0U, last_ack_seq: 0UL, last_ack_delivery: 0UL, fault_key: b"", fault_value: b"" }
    if read_flag(state.visible_path) { state.visible_tail = 1UL }
    if @fs.exists(state.acked_path) { state.acked = parse_u64(@fs.read_file(state.acked_path).text()) }
    if @fs.exists(state.claim_path) { state.claim_count = parse_u64(@fs.read_file(state.claim_path).text()) }
    let token_path = if args.length() > 3 { args[3] } else { dir + "/tokens" }
    if @fs.exists(token_path) { state.token_data = @fs.read_file(token_path).binary() }
    let mut li = 1UL
    while li <= state.acked {
      ignore(state.ledger.claim(li))
      ignore(state.ledger.ack(li))
      li = li + 1UL
    }
    if @fs.exists(state.group_ledger_path) {
      match @group.decode_ledger_snapshot(@fs.read_file(state.group_ledger_path).binary()[:], 1UL) {
        @group.LedgerSnapshot(l) => { state.ledger = l; state.acked = l.ack_floor() }
        _ => ()
      }
    }
    if @fs.exists(state.data_path) {
      match @store_native.decode_batches(@fs.read_file(state.data_path).binary()[:]) {
        @store_native.Batches(bs) => {
          let mut n = 0UL
          for b in bs { n = n + b.records.length().to_uint64() }
          state.visible_tail = n
        }
        _ => ()
      }
    }
    let mut has0 = false
    let mut has1 = false
    let mut w0 = @store_native.witness_initial(b'\x00')
    let mut w1 = @store_native.witness_initial(b'\x01')
    if @fs.exists(state.commit0_path) {
      match @store_native.decode_witness(@fs.read_file(state.commit0_path).binary()[:]) {
        @store_native.Witness(w) => { has0 = true; w0 = w }
        _ => ()
      }
    }
    if @fs.exists(state.commit1_path) {
      match @store_native.decode_witness(@fs.read_file(state.commit1_path).binary()[:]) {
        @store_native.Witness(w) => { has1 = true; w1 = w }
        _ => ()
      }
    }
    if has0 && has1 && w0.generation == w1.generation && !@store_native.same_witness_content(w0, w1) {
      println("commit witness conflict: same generation differs")
      return
    }
    let mut chosen = @store_native.witness_initial(b'\x00')
    let mut has_witness = false
    if has0 { chosen = w0; has_witness = true }
    if has1 && (!has_witness || w1.generation > chosen.generation) { chosen = w1; has_witness = true }
    if !has_witness {
      @fs.write_file(state.commit0_path, @store_native.encode_witness(@store_native.witness_initial(b'\x00')), sync=Full)
      @fs.write_file(state.commit1_path, @store_native.encode_witness(@store_native.witness_initial(b'\x01')), sync=Full)
    } else {
      if @fs.exists(state.data_path) {
        let digest = @store_native.sha256(@fs.read_file(state.data_path).binary()[:])
        if chosen.prefix_hash != digest { println("commit witness prefix hash mismatch"); return }
      }
      if chosen.commit_end != state.visible_tail + 1UL { println("commit witness commit_end mismatch"); return }
    }
    state.witness_generation = chosen.generation
    state.witness_slot = chosen.slot
    let server = @socket.TcpServer(@socket.Addr::parse(addr))
    if admin_addr == "" {
      println("brokerlet listening on " + addr)
      while true {
        let (tcp, _) = server.accept()
        serve_session(tcp, state)
      }
    } else {
      let admin_server = @socket.TcpServer(@socket.Addr::parse(admin_addr))
      @async.with_task_group(root => {
        root.spawn_bg() <| () => { admin_loop(admin_server) }
        if admin_only {
          @async.sleep(600000)
        } else {
          println("brokerlet listening on " + addr)
          while true {
            let (tcp, _) = server.accept()
            serve_session(tcp, state)
          }
        }
      })
    }
  })
}

///|
fn parse_u64(s : String) -> UInt64 {
  let mut v = 0UL
  for c in s {
    if c >= '0' && c <= '9' {
      v = v * 10UL + (c.to_int() - '0'.to_int()).to_uint64()
    }
  }
  v
}
///|
fn encode_pull_end(req_id : UInt, sent : UInt, nbytes : UInt) -> Bytes {
  let out : Array[Byte] = []
  let total = 20U
  out.push((total >> 24).to_byte())
  out.push((total >> 16).to_byte())
  out.push((total >> 8).to_byte())
  out.push(total.to_byte())
  out.push(0x09)
  out.push(0)
  out.push((req_id >> 24).to_byte())
  out.push((req_id >> 16).to_byte())
  out.push((req_id >> 8).to_byte())
  out.push(req_id.to_byte())
  out.push(0x0B)
  out.push(0)
  out.push(0)
  out.push(0)
  out.push(0)
  out.push(8)
  out.push((sent >> 24).to_byte())
  out.push((sent >> 16).to_byte())
  out.push((sent >> 8).to_byte())
  out.push(sent.to_byte())
  out.push((nbytes >> 24).to_byte())
  out.push((nbytes >> 16).to_byte())
  out.push((nbytes >> 8).to_byte())
  out.push(nbytes.to_byte())
  Bytes::from_array(out)
}