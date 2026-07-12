package com.bbc.obsdemo.service.events;

import events.IMessage;
import org.joda.time.DateTime;

import java.util.HashMap;
import java.util.Map;

public class MediaEncodedEvent implements IMessage {

    private String mediaId;
    private float bitRate;

    public MediaEncodedEvent(String mediaId, float bitRate) {
        this.mediaId = mediaId;
        this.bitRate = bitRate;
    }

    @Override
    public String getName() {
        return "media_encoded";
    }

    @Override
    public Map<String, String> getPayload() {
        Map<String, String> payload = new HashMap<String, String>();
        payload.put("id", mediaId);
        payload.put("bitRate", String.valueOf(bitRate));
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
