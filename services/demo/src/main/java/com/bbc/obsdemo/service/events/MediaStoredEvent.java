package com.bbc.obsdemo.service.events;

import events.IMessage;
import org.joda.time.DateTime;

import java.util.HashMap;
import java.util.Map;

public class MediaStoredEvent implements IMessage {

    private String mediaId;
    private String uri;

    public MediaStoredEvent(String mediaId, String uri) {
        this.mediaId = mediaId;
        this.uri = uri;
    }

    @Override
    public String getName() {
        return "media_stored";
    }

    @Override
    public Map<String, String> getPayload() {
        Map<String, String> payload = new HashMap<String, String>();
        payload.put("id", mediaId);
        payload.put("uri", uri);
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
