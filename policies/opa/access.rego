package continuousguard.access

# Default-deny posture. Every grant must be explicit.
# NIST SP 800-207 tenet 6: authentication and authorization are dynamic and
# strictly enforced before access.
default allow := false

# Skeleton — real rules land in Phase 5.
# Until then, the only path that's allowed is the unauthenticated health probe,
# which intentionally never goes through OPA in production but is included here
# so the bundle has at least one positive test path.
allow if {
    input.path == "/healthz"
    input.method == "GET"
}
