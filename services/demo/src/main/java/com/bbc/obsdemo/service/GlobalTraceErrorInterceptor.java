package com.bbc.obsdemo.service;

import io.opentelemetry.api.trace.Span;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.server.ResponseStatusException;

@RestControllerAdvice
public class GlobalTraceErrorInterceptor {

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Object> handleResponseStatusException(ResponseStatusException ex) {
        // 1. Manually intercept the active OTel trace span for this request thread
        Span currentSpan = Span.current();

        if (currentSpan.isRecording()) {
            // 2. Explicitly log the full exception object onto the Tempo trace span
            currentSpan.recordException(ex);
            // 3. Mark the trace state status flag explicitly as an ERROR
            currentSpan.setStatus(io.opentelemetry.api.trace.StatusCode.ERROR, ex.getReason());
        }

        // 4. Return the standard response payload unchanged so your simulation code behaves normally
        return new ResponseEntity<>(ex.getBody(), ex.getStatusCode());
    }
}