/// Core metric registry subset: docs 09 ADR-801. Registers names/kinds and
/// exposes two business counters bound to the E2 loop.

///|
pub enum MetricKind {
  Counter
  Gauge
}

///|
pub(all) struct MetricDef {
  name : String
  kind : MetricKind
  unit : String
  labels : String
}

///|
pub fn core_metrics() -> Array[MetricDef] {
  [
    { name: "mortarmq_broker_uptime_seconds", kind: Gauge, unit: "s", labels: "" },
    { name: "mortarmq_connections", kind: Gauge, unit: "connections", labels: "" },
    { name: "mortarmq_leader_epoch", kind: Gauge, unit: "epoch", labels: "" },
    { name: "mortarmq_quorum_state", kind: Gauge, unit: "enum", labels: "" },
    { name: "mortarmq_topic_messages_produced_total", kind: Counter, unit: "records", labels: "topic" },
    { name: "mortarmq_topic_messages_delivered_total", kind: Counter, unit: "obligations", labels: "topic" },
    { name: "mortarmq_topic_messages_dropped_total", kind: Counter, unit: "obligations", labels: "topic" },
    { name: "mortarmq_topic_messages_dlq_total", kind: Counter, unit: "obligations", labels: "topic" },
    { name: "mortarmq_topic_bytes_total", kind: Counter, unit: "bytes", labels: "topic" },
    { name: "mortarmq_partition_depth", kind: Gauge, unit: "seq", labels: "topic,partition" },
    { name: "mortarmq_partition_last_seq", kind: Gauge, unit: "seq", labels: "topic,partition" },
    { name: "mortarmq_group_lag", kind: Gauge, unit: "seq", labels: "topic,group" },
    { name: "mortarmq_group_in_flight", kind: Gauge, unit: "obligations", labels: "topic,group" },
    { name: "mortarmq_group_retries_total", kind: Counter, unit: "tries", labels: "topic,group" },
    { name: "mortarmq_e2e_latency_ms", kind: Gauge, unit: "ms", labels: "quantile" },
  ]
}

///|
pub fn is_registered(name : String) -> Bool {
  for m in core_metrics() {
    if m.name == name { return true }
  }
  false
}

///|
pub fn render_business(produced : UInt64, delivered : UInt64) -> String {
  "mortarmq_topic_messages_produced_total{topic=\"t\"} " + produced.to_string() + "\n" +
  "mortarmq_topic_messages_delivered_total{topic=\"t\"} " + delivered.to_string() + "\n"
}
///|
pub fn render_e2(produced : UInt64, delivered : UInt64, last_seq : UInt64, depth : UInt64, inflight : UInt64) -> String {
  render_business(produced, delivered) +
  "mortarmq_partition_last_seq{topic=\"t\",partition=\"0\"} " + last_seq.to_string() + "\n" +
  "mortarmq_partition_depth{topic=\"t\",partition=\"0\"} " + depth.to_string() + "\n" +
  "mortarmq_group_in_flight{topic=\"t\",group=\"g\"} " + inflight.to_string() + "\n"
}