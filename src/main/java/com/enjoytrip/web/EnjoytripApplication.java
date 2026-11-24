package com.enjoytrip.web;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
@MapperScan("com.enjoytrip.web.dao")
public class EnjoytripApplication {

    public static void main(String[] args) {
        SpringApplication.run(EnjoytripApplication.class, args);
	}

}
