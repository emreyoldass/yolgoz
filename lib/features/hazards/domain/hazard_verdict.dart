/// Community vote verdict for an existing road hazard.
enum HazardVerdict {
  /// Confirms the hazard is still present on the road.
  stillThere('still_there'),

  /// Reports that the hazard has been repaired or removed.
  fixed('fixed');

  const HazardVerdict(this.wireValue);

  /// Wire value expected by the Supabase `vote_hazard` RPC (`p_verdict`).
  final String wireValue;
}
