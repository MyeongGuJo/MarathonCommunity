package com.enjoytrip.web.controller;

import jakarta.servlet.http.HttpServletResponse;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/** Vue Router history mode에서 새로고침 및 직접 URL 접근을 지원한다. */
@Controller
public class HomeController {

    @GetMapping({
        "/", "/home", "/account", "/ai-chat", "/picks",
        "/passport", "/passport/**", "/runners/**", "/signup",
        "/community", "/community/**",
        "/marathons", "/marathons/**"
    })
    public String vueApplication(HttpServletResponse response) {
        response.setHeader("Referrer-Policy", "same-origin");
        response.setHeader("X-Content-Type-Options", "nosniff");
        return "forward:/index.html";
    }
}
