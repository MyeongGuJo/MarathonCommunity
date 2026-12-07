package com.enjoytrip.web.config;

import org.springframework.ai.tool.ToolCallbackProvider;
import org.springframework.ai.tool.method.MethodToolCallbackProvider;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import com.enjoytrip.web.tool.TourTools;

@Configuration
public class TourToolConfig {
    @Bean
    public ToolCallbackProvider tourToolCallbacks(TourTools tourTools) {
        return MethodToolCallbackProvider.builder().toolObjects(tourTools).build();
    }
}
