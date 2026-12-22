///|
test "core metric registry has the ADR-801 business names" {
  assert_eq(@telemetry.core_metrics().length(), 15)
  assert_eq(@telemetry.is_registered("mortarmq_topic_messages_produced_total"), true)
  assert_eq(@telemetry.is_registered("not_a_metric"), false)
  assert_eq(@telemetry.render_business(1UL, 1UL), "mortarmq_topic_messages_produced_total{topic=\"t\"} 1\nmortarmq_topic_messages_delivered_total{topic=\"t\"} 1\n")
}
///|
test "render_e2 adds partition and group gauges" {
  let s = @telemetry.render_e2(1UL, 1UL, 1UL, 0UL, 0UL)
  assert_eq(s.contains("mortarmq_partition_last_seq{topic=\"t\",partition=\"0\"} 1"), true)
  assert_eq(s.contains("mortarmq_group_in_flight{topic=\"t\",group=\"g\"} 0"), true)
}