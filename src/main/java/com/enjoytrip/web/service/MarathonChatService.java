package com.enjoytrip.web.service;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.tool.MarathonTools;

@Service
public class MarathonChatService {

    private final ChatClient chat;
    public MarathonChatService(
        MarathonTools tools,
        ChatClient.Builder builder, @Value("classpath:prompts/marathon-recommendation.txt") Resource prompt){
        this.chat = builder.defaultSystem(prompt).defaultTools(tools).build();
    }

    public String answer(String question) {
        if(question == null || question.isBlank() || question.length() > 500) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                "질문을 1~500자로 입력해 주세요.");
        }

        return chat.prompt().user(question).call().content();
    }
}
