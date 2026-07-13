package com.bbc.obsdemo.service;

import com.bbc.obsdemo.service.events.MediaDiscardedEvent;
import com.bbc.obsdemo.service.events.MediaEncodedEvent;
import com.bbc.obsdemo.service.events.MediaReceivedEvent;
import com.bbc.obsdemo.service.events.MediaStoredEvent;
import events.dispatcher.IDispatch;
import events.formatter.ISerializeMessage;
import events.formatter.family.cloudevent.v1.CloudEventSerializer;
import events.publisher.IPublish;
import events.publisher.kafka.KafkaTopicPublisher;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.util.concurrent.ThreadLocalRandom;
import java.util.List;
import java.util.Map;

@RestController
public class HelloController {

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @GetMapping("/")
    public String sayHello()
    {
        long latency = ThreadLocalRandom.current().nextLong(50, 101);
        try {
            Thread.sleep(latency);
        } catch (Exception e) {}

        return "Hello from Spring Boot running inside Java 25!";
    }

    @GetMapping("/products")
    public List<Map<String, Object>> getProducts() {

        long latency = ThreadLocalRandom.current().nextLong(100, 201);
        try {
            Thread.sleep(latency);
        } catch (Exception e) {}

        if (ThreadLocalRandom.current().nextInt(1, 11) == 1) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Simulated SLA Failure (10% standard deviation test)"
            );
        }

        return jdbcTemplate.queryForList("SELECT * FROM products WHERE stock > 0");
    }

    @GetMapping("/media/received/{id}")
    public String sendMediaReceived(@PathVariable String id) {

        MediaReceivedEvent event = new MediaReceivedEvent(id);
        ISerializeMessage serializer = new CloudEventSerializer("obs-demo-service", "cloudevent");
        IPublish topicPublisher = new KafkaTopicPublisher(serializer, "kafka:9092", "obs-demo-topic");

        try {
            topicPublisher.publish(event);
        }
        catch (Exception e) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR
            );
        }

        return "";
    }

    @GetMapping("/media/encoded/{id}")
    public String sendMediaEncoded(@PathVariable String id) {

        MediaEncodedEvent event = new MediaEncodedEvent(id, 123);
        ISerializeMessage serializer = new CloudEventSerializer("obs-demo-service", "cloudevent");
        IPublish topicPublisher = new KafkaTopicPublisher(serializer, "kafka:9092", "obs-demo-topic");

        try {
            topicPublisher.publish(event);
        }
        catch (Exception e) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR
            );
        }

        return "";
    }

    @GetMapping("/media/stored/{id}")
    public String sendMediaStored(@PathVariable String id) {

        MediaStoredEvent event = new MediaStoredEvent(id, "nice://location");
        ISerializeMessage serializer = new CloudEventSerializer("obs-demo-service", "cloudevent");
        IPublish topicPublisher = new KafkaTopicPublisher(serializer, "kafka:9092", "obs-demo-topic");

        try {
            topicPublisher.publish(event);
        }
        catch (Exception e) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR
            );
        }

        return "";
    }

    @GetMapping("/media/discarded/{id}")
    public String sendMediaDiscarded(@PathVariable String id) {

        MediaDiscardedEvent event = new MediaDiscardedEvent(id);
        ISerializeMessage serializer = new CloudEventSerializer("obs-demo-service", "cloudevent");
        IPublish topicPublisher = new KafkaTopicPublisher(serializer, "kafka:9092", "obs-demo-topic");

        try {
            topicPublisher.publish(event);
        }
        catch (Exception e) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR
            );
        }

        return "";
    }

}
