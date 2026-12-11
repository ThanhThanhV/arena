package com.academy.arena.security;

import java.io.Serializable;
import java.security.Principal;

public record AccountPrincipal(
        Long accountId,
        Long playerId,
        String username
) implements Principal, Serializable {

    @Override
    public String getName() {
        return username;
    }
}
