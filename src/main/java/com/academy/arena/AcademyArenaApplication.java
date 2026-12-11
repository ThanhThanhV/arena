package com.academy.arena;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class AcademyArenaApplication {

    public static void main(String[] args) {
        SpringApplication.run(AcademyArenaApplication.class, args);
    }
}
