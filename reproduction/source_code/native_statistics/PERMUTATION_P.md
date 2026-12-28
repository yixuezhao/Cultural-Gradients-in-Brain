# Plotting empirical probabilities

Permutation and spin distribution plots calculate `mean(abs(null) >= abs(observed))` from the source arrays, without a +1 correction. Existing p fields do not determine the new distribution annotations. Combined spin/permutation tests retain their joint criterion. Bootstrap distributions retain their own specified definition. Null generation, observed statistics, model estimates and confidence intervals are not changed by this plotting calculation.
