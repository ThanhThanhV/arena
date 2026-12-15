package com.academy.arena.controller;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

@Controller
public class PageController {

    @GetMapping("/")
    public String index(Model model) {
        model.addAttribute("appTitle", "Học Viện Chiến Đấu - Academy Arena");
        model.addAttribute("appVersion", "v2-classic");
        return "index";
    }
}
