package com.bbc.obsdemo.service.events;

import events.IMessage;
import org.joda.time.DateTime;

import java.util.HashMap;
import java.util.Map;

public class MediaReceivedEvent implements IMessage {

    private String mediaId;

    public MediaReceivedEvent(String mediaId) {
        this.mediaId = mediaId;
    }

    @Override
    public String getName() {
        return "media_received";
    }

    @Override
    public Map<String, String> getPayload() {
        Map<String, String> payload = new HashMap<String, String>();
        payload.put("id", mediaId);
        return payload;
    }

    @Override
    public Integer getVersion() {
        return 1;
    }

    @Override
    public DateTime getOccurredAt() {
        return DateTime.now();
    }

    @Override
    public String getCategory() {
        return "event";
    }
}
